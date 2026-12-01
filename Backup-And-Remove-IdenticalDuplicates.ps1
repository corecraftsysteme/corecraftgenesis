#requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$Execute
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Root = 'C:\corecraftgenesis-github'
$ScriptName = 'Backup-And-Remove-IdenticalDuplicates.ps1'
$Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
# Backup bewusst außerhalb des Git-Repositorys ablegen.
$BackupRoot = "C:\corecraftgenesis-cleanup-backup-$Timestamp"
$BackupFilesRoot = Join-Path $BackupRoot 'files'
$ManifestPath = Join-Path $BackupRoot 'cleanup-manifest.csv'
function Get-NormalizedRelativePath {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )
    return $Path.Replace('\', '/').TrimStart('./')
}
function Test-GitUntrackedFile {
    param(
        [Parameter(Mandatory)]
        [string]$RelativePath,
        [Parameter(Mandatory)]
        [System.Collections.Generic.HashSet[string]]$UntrackedSet
    )
    $Normalized = Get-NormalizedRelativePath -Path $RelativePath
    return $UntrackedSet.Contains($Normalized)
}
Set-Location -LiteralPath $Root
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host ' BACKUP-FIRST DUPLICATE CLEANUP' -ForegroundColor Cyan
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "Repository : $Root"
Write-Host "Modus      : $(if ($Execute) { 'EXECUTE' } else { 'DRY RUN' })"
if (-not (Test-Path -LiteralPath (Join-Path $Root '.git') -PathType Container)) {
    throw "Kein Git-Repository gefunden: $Root"
}
Write-Host "`n=== 1. REPOSITORY CHECK ===" -ForegroundColor Cyan
$ResolvedRoot = (git rev-parse --show-toplevel 2>$null).Trim()
if ($LASTEXITCODE -ne 0) {
    throw 'git rev-parse ist fehlgeschlagen.'
}
if ([System.IO.Path]::GetFullPath($ResolvedRoot).TrimEnd('\') -ne
    [System.IO.Path]::GetFullPath($Root).TrimEnd('\')) {
    throw "Falsches Repository: $ResolvedRoot"
}
Write-Host 'REPOSITORY: PASS' -ForegroundColor Green
Write-Host "`n=== 2. TRACKED DIFF SAFETY CHECK ===" -ForegroundColor Cyan
git diff --check
if ($LASTEXITCODE -ne 0) {
    throw 'git diff --check meldet Fehler. Bereinigung abgebrochen.'
}
Write-Host 'TRACKED DIFF CHECK: PASS' -ForegroundColor Green
Write-Host 'Hinweis: Bereits vorhandene getrackte Änderungen werden nicht verändert.' -ForegroundColor Yellow
Write-Host "`n=== 3. UNTRACKED FILE INVENTORY ===" -ForegroundColor Cyan
$UntrackedList = @(
    git ls-files --others --exclude-standard
) |
    ForEach-Object {
        Get-NormalizedRelativePath -Path $_
    } |
    Where-Object {
        $_
    }
$UntrackedSet = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::OrdinalIgnoreCase
)
foreach ($RelativePath in $UntrackedList) {
    [void]$UntrackedSet.Add($RelativePath)
}
Write-Host "UNTRACKED FILES: $($UntrackedSet.Count)"
Write-Host "`n=== 4. DUPLICATE CANDIDATE ANALYSIS ===" -ForegroundColor Cyan
$Candidates = @(
    Get-ChildItem `
        -LiteralPath $Root `
        -Recurse `
        -File `
        -Force `
        -ErrorAction SilentlyContinue |
    Where-Object {
        $_.FullName -notlike "$Root\.git\*" -and
        $_.Name -match '\s\(2\)(?=\.|$)'
    }
)
$Analysis = foreach ($Duplicate in $Candidates) {
    $DuplicateRelative = [System.IO.Path]::GetRelativePath(
        $Root,
        $Duplicate.FullName
    )
    $DuplicateRelativeNormalized =
        Get-NormalizedRelativePath -Path $DuplicateRelative
    $OriginalName = $Duplicate.Name -replace '\s\(2\)(?=\.|$)', ''
    $OriginalPath = Join-Path $Duplicate.DirectoryName $OriginalName
    $IsUntracked = Test-GitUntrackedFile `
        -RelativePath $DuplicateRelativeNormalized `
        -UntrackedSet $UntrackedSet
    $OriginalExists = Test-Path `
        -LiteralPath $OriginalPath `
        -PathType Leaf
    $DuplicateHash = $null
    $OriginalHash = $null
    $SameHash = $false
    if ($IsUntracked -and $OriginalExists) {
        $DuplicateHash = (
            Get-FileHash `
                -LiteralPath $Duplicate.FullName `
                -Algorithm SHA256
        ).Hash
        $OriginalHash = (
            Get-FileHash `
                -LiteralPath $OriginalPath `
                -Algorithm SHA256
        ).Hash
        $SameHash = $DuplicateHash -eq $OriginalHash
    }
    $Approved = $IsUntracked -and $OriginalExists -and $SameHash
    [PSCustomObject]@{
        DuplicateRelative = $DuplicateRelativeNormalized
        DuplicatePath     = $Duplicate.FullName
        OriginalPath      = $OriginalPath
        IsUntracked       = $IsUntracked
        OriginalExists    = $OriginalExists
        SameHash          = $SameHash
        Approved          = $Approved
        SHA256            = $DuplicateHash
        Length            = $Duplicate.Length
        Status            = if ($Approved) {
            'APPROVED'
        }
        elseif (-not $IsUntracked) {
            'SKIP_NOT_UNTRACKED'
        }
        elseif (-not $OriginalExists) {
            'SKIP_ORIGINAL_MISSING'
        }
        else {
            'SKIP_HASH_DIFFERENT'
        }
    }
}
$ApprovedCandidates = @(
    $Analysis |
        Where-Object Approved |
        Sort-Object DuplicateRelative
)
$RejectedCandidates = @(
    $Analysis |
        Where-Object { -not $_.Approved } |
        Sort-Object DuplicateRelative
)
$Analysis |
    Select-Object DuplicateRelative, Status, Length |
    Format-Table -AutoSize -Wrap
Write-Host "`nCANDIDATES TOTAL : $($Analysis.Count)"
Write-Host "APPROVED         : $($ApprovedCandidates.Count)" -ForegroundColor Green
Write-Host "SKIPPED          : $($RejectedCandidates.Count)" -ForegroundColor Yellow
if ($ApprovedCandidates.Count -eq 0) {
    Write-Host "`nKeine sicheren Duplikate gefunden." -ForegroundColor Yellow
    Write-Host 'Es wurde nichts verändert.' -ForegroundColor Green
    return
}
Write-Host "`n=== 5. APPROVED FILES ===" -ForegroundColor Cyan
$ApprovedCandidates |
    Select-Object DuplicateRelative, OriginalPath, SHA256 |
    Format-Table -AutoSize -Wrap
if (-not $Execute) {
    Write-Host "`n=== DRY RUN RESULT ===" -ForegroundColor Cyan
    Write-Host "Sichere Kandidaten: $($ApprovedCandidates.Count)" -ForegroundColor Green
    Write-Host 'Keine Datei kopiert.' -ForegroundColor Green
    Write-Host 'Keine Datei gelöscht.' -ForegroundColor Green
    Write-Host 'Kein Git-Staging, Commit oder Push.' -ForegroundColor Green
    Write-Host "`nFür die tatsächliche Ausführung:" -ForegroundColor Yellow
    Write-Host ".\$ScriptName -Execute" -ForegroundColor White
    return
}
Write-Host "`n=== 6. CREATE EXTERNAL BACKUP ===" -ForegroundColor Cyan
New-Item `
    -ItemType Directory `
    -Path $BackupFilesRoot `
    -Force |
    Out-Null
$Manifest = [System.Collections.Generic.List[object]]::new()
foreach ($Item in $ApprovedCandidates) {
    $BackupPath = Join-Path `
        $BackupFilesRoot `
        $Item.DuplicateRelative.Replace('/', '\')
    $BackupDirectory = Split-Path -Parent $BackupPath
    New-Item `
        -ItemType Directory `
        -Path $BackupDirectory `
        -Force |
        Out-Null
    Copy-Item `
        -LiteralPath $Item.DuplicatePath `
        -Destination $BackupPath `
        -Force
    if (-not (Test-Path -LiteralPath $BackupPath -PathType Leaf)) {
        throw "Backup fehlt nach Copy-Item: $BackupPath"
    }
    $BackupHash = (
        Get-FileHash `
            -LiteralPath $BackupPath `
            -Algorithm SHA256
    ).Hash
    if ($BackupHash -ne $Item.SHA256) {
        throw "Backup-Hash stimmt nicht: $($Item.DuplicateRelative)"
    }
    $Manifest.Add(
        [PSCustomObject]@{
            DuplicateRelative = $Item.DuplicateRelative
            OriginalPath      = $Item.OriginalPath
            OriginalSHA256    = $Item.SHA256
            BackupPath        = $BackupPath
            BackupSHA256      = $BackupHash
            Length            = $Item.Length
            BackupStatus      = 'VERIFIED'
            DeleteStatus      = 'PENDING'
        }
    )
    Write-Host "BACKUP PASS: $($Item.DuplicateRelative)" -ForegroundColor Green
}
$Manifest |
    Export-Csv `
        -LiteralPath $ManifestPath `
        -NoTypeInformation `
        -Encoding utf8
Write-Host "`nBACKUP DIRECTORY: $BackupRoot" -ForegroundColor Green
Write-Host "MANIFEST        : $ManifestPath" -ForegroundColor Green
Write-Host "`n=== 7. COMPLETE BACKUP VERIFICATION ===" -ForegroundColor Cyan
foreach ($Entry in $Manifest) {
    if (-not (Test-Path -LiteralPath $Entry.BackupPath -PathType Leaf)) {
        throw "Backup-Prüfung fehlgeschlagen: $($Entry.BackupPath)"
    }
    $CurrentBackupHash = (
        Get-FileHash `
            -LiteralPath $Entry.BackupPath `
            -Algorithm SHA256
    ).Hash
    if ($CurrentBackupHash -ne $Entry.OriginalSHA256) {
        throw "Backup-Hashprüfung fehlgeschlagen: $($Entry.BackupPath)"
    }
}
Write-Host 'ALL BACKUPS VERIFIED: PASS' -ForegroundColor Green
Write-Host "`n=== 8. FINAL PRE-DELETE CHECK ===" -ForegroundColor Cyan
foreach ($Item in $ApprovedCandidates) {
    if (-not (Test-Path -LiteralPath $Item.DuplicatePath -PathType Leaf)) {
        throw "Duplikat vor Löschung nicht mehr vorhanden: $($Item.DuplicatePath)"
    }
    if (-not (Test-Path -LiteralPath $Item.OriginalPath -PathType Leaf)) {
        throw "Original vor Löschung nicht mehr vorhanden: $($Item.OriginalPath)"
    }
    if (-not (
        Test-GitUntrackedFile `
            -RelativePath $Item.DuplicateRelative `
            -UntrackedSet $UntrackedSet
    )) {
        throw "Datei ist nicht als untracked bestätigt: $($Item.DuplicateRelative)"
    }
    $CurrentDuplicateHash = (
        Get-FileHash `
            -LiteralPath $Item.DuplicatePath `
            -Algorithm SHA256
    ).Hash
    $CurrentOriginalHash = (
        Get-FileHash `
            -LiteralPath $Item.OriginalPath `
            -Algorithm SHA256
    ).Hash
    if ($CurrentDuplicateHash -ne $CurrentOriginalHash) {
        throw "Hash hat sich geändert: $($Item.DuplicateRelative)"
    }
    if ($CurrentDuplicateHash -ne $Item.SHA256) {
        throw "Duplikat wurde seit der Analyse verändert: $($Item.DuplicateRelative)"
    }
}
Write-Host 'FINAL PRE-DELETE CHECK: PASS' -ForegroundColor Green
Write-Host "`n=== 9. REMOVE VERIFIED DUPLICATES ===" -ForegroundColor Cyan
foreach ($Item in $ApprovedCandidates) {
    Remove-Item `
        -LiteralPath $Item.DuplicatePath `
        -Force
    if (Test-Path -LiteralPath $Item.DuplicatePath) {
        throw "Löschen fehlgeschlagen: $($Item.DuplicatePath)"
    }
    $ManifestEntry = $Manifest |
        Where-Object {
            $_.DuplicateRelative -eq $Item.DuplicateRelative
        } |
        Select-Object -First 1
    $ManifestEntry.DeleteStatus = 'REMOVED'
    Write-Host "REMOVED: $($Item.DuplicateRelative)" -ForegroundColor Green
}
$Manifest |
    Export-Csv `
        -LiteralPath $ManifestPath `
        -NoTypeInformation `
        -Encoding utf8
Write-Host "`n=== 10. POST-CLEANUP VALIDATION ===" -ForegroundColor Cyan
$StillPresent = @(
    $ApprovedCandidates |
        Where-Object {
            Test-Path -LiteralPath $_.DuplicatePath
        }
)
if ($StillPresent.Count -gt 0) {
    throw "$($StillPresent.Count) bestätigte Duplikate sind noch vorhanden."
}
git diff --check
if ($LASTEXITCODE -ne 0) {
    throw 'git diff --check ist nach der Bereinigung fehlgeschlagen.'
}
Write-Host 'POST-CLEANUP DIFF CHECK: PASS' -ForegroundColor Green
Write-Host "`n=== FINAL GIT STATUS ===" -ForegroundColor Cyan
git status --short --branch
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host ' CLEANUP COMPLETE' -ForegroundColor Green
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "Entfernte Duplikate : $($ApprovedCandidates.Count)"
Write-Host "Backup              : $BackupRoot"
Write-Host "Manifest            : $ManifestPath"
Write-Host 'Git add/commit/push : NICHT AUSGEFÜHRT'
