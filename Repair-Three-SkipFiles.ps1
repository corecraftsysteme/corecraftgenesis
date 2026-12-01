#requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$Execute
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$Root = 'C:\corecraftgenesis-github'
$Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupRoot = "C:\corecraftgenesis-repair-backup-$Timestamp"
$BackupFiles = Join-Path $BackupRoot 'files'
$ManifestPath = Join-Path $BackupRoot 'repair-manifest.csv'
$GitIgnoreTarget = Join-Path $Root '.gitignore'
$GitIgnoreSource = Join-Path $Root ' (2).gitignore'
$ScriptTarget = Join-Path $Root 'New-TechArticleIndexes.ps1'
$ScriptSource = Join-Path $Root 'New-TechArticleIndexes (2).ps1'
$IndexTarget = Join-Path $Root 'index.html'
$IndexSource = Join-Path $Root 'index (2).html'
function Get-SHA256 {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )
    return (
        Get-FileHash -LiteralPath $Path -Algorithm SHA256
    ).Hash
}
function Copy-VerifiedBackup {
    param(
        [Parameter(Mandatory)]
        [string]$SourcePath,
        [Parameter(Mandatory)]
        [string]$RelativeBackupPath
    )
    $Destination = Join-Path $BackupFiles $RelativeBackupPath
    $DestinationDirectory = Split-Path -Parent $Destination
    New-Item `
        -ItemType Directory `
        -Path $DestinationDirectory `
        -Force |
        Out-Null
    Copy-Item `
        -LiteralPath $SourcePath `
        -Destination $Destination `
        -Force
    if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) {
        throw "Backup wurde nicht erstellt: $Destination"
    }
    $SourceHash = Get-SHA256 -Path $SourcePath
    $BackupHash = Get-SHA256 -Path $Destination
    if ($SourceHash -ne $BackupHash) {
        throw "Backup-Hash stimmt nicht: $SourcePath"
    }
    return [PSCustomObject]@{
        SourcePath = $SourcePath
        BackupPath = $Destination
        SHA256     = $SourceHash
        Status     = 'VERIFIED'
    }
}
function Test-PowerShellSyntax {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )
    $Tokens = $null
    $Errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile(
        $Path,
        [ref]$Tokens,
        [ref]$Errors
    )
    return @($Errors)
}
Set-Location -LiteralPath $Root
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host ' BACKUP-FIRST REPAIR' -ForegroundColor Cyan
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "Repository : $Root"
Write-Host "Modus      : $(if ($Execute) { 'EXECUTE' } else { 'DRY RUN' })"
Write-Host "`n=== 1. REPOSITORY CHECK ===" -ForegroundColor Cyan
if (-not (Test-Path -LiteralPath (Join-Path $Root '.git') -PathType Container)) {
    throw "Kein Git-Repository gefunden: $Root"
}
$RepositoryRoot = (git rev-parse --show-toplevel 2>$null).Trim()
if ($LASTEXITCODE -ne 0) {
    throw 'git rev-parse ist fehlgeschlagen.'
}
if (
    [System.IO.Path]::GetFullPath($RepositoryRoot).TrimEnd('\') -ne
    [System.IO.Path]::GetFullPath($Root).TrimEnd('\')
) {
    throw "Falsches Repository: $RepositoryRoot"
}
Write-Host 'REPOSITORY: PASS' -ForegroundColor Green
git diff --check
if ($LASTEXITCODE -ne 0) {
    throw 'Der vorhandene Git-Diff enthält Fehler.'
}
Write-Host 'DIFF CHECK: PASS' -ForegroundColor Green
Write-Host "`n=== 2. REQUIRED FILE CHECK ===" -ForegroundColor Cyan
$RequiredFiles = @(
    $GitIgnoreTarget,
    $GitIgnoreSource,
    $ScriptTarget,
    $ScriptSource,
    $IndexTarget,
    $IndexSource
)
foreach ($Path in $RequiredFiles) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Erforderliche Datei fehlt: $Path"
    }
    $Item = Get-Item -LiteralPath $Path
    Write-Host (
        "FOUND: {0} ({1} Bytes)" -f $Item.Name, $Item.Length
    ) -ForegroundColor Green
}
Write-Host "`n=== 3. GIT SAFETY CHECK ===" -ForegroundColor Cyan
$UntrackedFiles = @(
    git ls-files --others --exclude-standard
)
$RequiredUntracked = @(
    ' (2).gitignore',
    'New-TechArticleIndexes (2).ps1',
    'index (2).html'
)
foreach ($RelativePath in $RequiredUntracked) {
    if ($UntrackedFiles -notcontains $RelativePath) {
        throw "Datei ist nicht als untracked bestätigt: $RelativePath"
    }
    Write-Host "UNTRACKED: PASS - $RelativePath" -ForegroundColor Green
}
$TrackedGitIgnore = git ls-files --error-unmatch -- '.gitignore' 2>$null
if ($LASTEXITCODE -ne 0) {
    throw '.gitignore ist nicht als getrackte Datei bestätigt.'
}
Write-Host 'TRACKED TARGET: PASS - .gitignore' -ForegroundColor Green
Write-Host "`n=== 4. GITIGNORE ANALYSIS ===" -ForegroundColor Cyan
$TargetRules = @(
    Get-Content -LiteralPath $GitIgnoreTarget |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ }
)
$SourceRules = @(
    Get-Content -LiteralPath $GitIgnoreSource |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ }
)
$TargetRuleSet = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::Ordinal
)
foreach ($Rule in $TargetRules) {
    [void]$TargetRuleSet.Add($Rule)
}
$MissingRules = @(
    $SourceRules |
        Where-Object { -not $TargetRuleSet.Contains($_) }
)
if ($MissingRules.Count -gt 0) {
    Write-Host 'Fehlende Regeln:' -ForegroundColor Yellow
    foreach ($Rule in $MissingRules) {
        Write-Host "  + $Rule"
    }
}
else {
    Write-Host 'Keine fehlenden Regeln.' -ForegroundColor Green
}
Write-Host "`n=== 5. POWERSHELL SCRIPT ANALYSIS ===" -ForegroundColor Cyan
$TargetScriptItem = Get-Item -LiteralPath $ScriptTarget
$SourceScriptItem = Get-Item -LiteralPath $ScriptSource
Write-Host "Zieldatei : $($TargetScriptItem.Length) Bytes"
Write-Host "Quelldatei: $($SourceScriptItem.Length) Bytes"
if ($TargetScriptItem.Length -ne 0) {
    throw 'New-TechArticleIndexes.ps1 ist nicht mehr leer. Reparatur abgebrochen.'
}
if ($SourceScriptItem.Length -eq 0) {
    throw 'New-TechArticleIndexes (2).ps1 ist leer. Reparatur abgebrochen.'
}
$SyntaxErrors = @(
    Test-PowerShellSyntax -Path $ScriptSource
)
if ($SyntaxErrors.Count -gt 0) {
    Write-Host 'POWERSHELL SYNTAX: FAIL' -ForegroundColor Red
    $SyntaxErrors |
        Select-Object Message, Extent |
        Format-List
    throw 'Das Quellskript enthält Syntaxfehler.'
}
Write-Host 'POWERSHELL SYNTAX: PASS' -ForegroundColor Green
Write-Host "`n=== 6. EMPTY INDEX ANALYSIS ===" -ForegroundColor Cyan
$IndexTargetItem = Get-Item -LiteralPath $IndexTarget
$IndexSourceItem = Get-Item -LiteralPath $IndexSource
Write-Host "index.html     : $($IndexTargetItem.Length) Bytes"
Write-Host "index (2).html : $($IndexSourceItem.Length) Bytes"
if ($IndexTargetItem.Length -eq 0) {
    throw 'index.html ist unerwartet leer. Reparatur abgebrochen.'
}
if ($IndexSourceItem.Length -ne 0) {
    throw 'index (2).html ist nicht leer. Reparatur abgebrochen.'
}
Write-Host 'EMPTY INDEX CHECK: PASS' -ForegroundColor Green
Write-Host "`n=== 7. REPAIR PLAN ===" -ForegroundColor Cyan
Write-Host "Gitignore-Regeln ergänzen : $($MissingRules.Count)"
Write-Host 'PowerShell-Skript ersetzen: JA'
Write-Host 'Leere index (2).html      : ENTFERNEN'
Write-Host 'Git add/commit/push        : NEIN'
if (-not $Execute) {
    Write-Host "`n=== DRY RUN COMPLETE ===" -ForegroundColor Green
    Write-Host 'Keine Datei kopiert.' -ForegroundColor Green
    Write-Host 'Keine Datei verändert.' -ForegroundColor Green
    Write-Host 'Keine Datei entfernt.' -ForegroundColor Green
    Write-Host "`nAusführung mit:" -ForegroundColor Yellow
    Write-Host '.\Repair-Three-SkipFiles.ps1 -Execute'
    return
}
Write-Host "`n=== 8. CREATE VERIFIED BACKUPS ===" -ForegroundColor Cyan
New-Item `
    -ItemType Directory `
    -Path $BackupFiles `
    -Force |
    Out-Null
$Manifest = [System.Collections.Generic.List[object]]::new()
$BackupItems = @(
    @{
        Path     = $GitIgnoreTarget
        Relative = 'original\.gitignore'
    },
    @{
        Path     = $GitIgnoreSource
        Relative = 'duplicates\ (2).gitignore'
    },
    @{
        Path     = $ScriptTarget
        Relative = 'original\New-TechArticleIndexes.ps1'
    },
    @{
        Path     = $ScriptSource
        Relative = 'duplicates\New-TechArticleIndexes (2).ps1'
    },
    @{
        Path     = $IndexTarget
        Relative = 'original\index.html'
    },
    @{
        Path     = $IndexSource
        Relative = 'duplicates\index (2).html'
    }
)
foreach ($BackupItem in $BackupItems) {
    $VerifiedBackup = Copy-VerifiedBackup `
        -SourcePath $BackupItem.Path `
        -RelativeBackupPath $BackupItem.Relative
    $Manifest.Add($VerifiedBackup)
    Write-Host "BACKUP PASS: $($BackupItem.Path)" -ForegroundColor Green
}
$Manifest |
    Export-Csv `
        -LiteralPath $ManifestPath `
        -Encoding utf8
Write-Host "BACKUP DIRECTORY: $BackupRoot" -ForegroundColor Green
Write-Host "MANIFEST        : $ManifestPath" -ForegroundColor Green
Write-Host "`n=== 9. MERGE GITIGNORE ===" -ForegroundColor Cyan
if ($MissingRules.Count -gt 0) {
    $CurrentGitIgnore = Get-Content -LiteralPath $GitIgnoreTarget -Raw
    $AppendBlock = @(
        '',
        '# Security and node data'
    ) + $MissingRules
    $NewGitIgnore = (
        $CurrentGitIgnore.TrimEnd("`r", "`n") +
        "`r`n" +
        ($AppendBlock -join "`r`n") +
        "`r`n"
    )
    Set-Content `
        -LiteralPath $GitIgnoreTarget `
        -Value $NewGitIgnore `
        -Encoding utf8NoBOM `
        -NoNewline
}
$UpdatedRules = @(
    Get-Content -LiteralPath $GitIgnoreTarget |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ }
)
foreach ($Rule in $SourceRules) {
    if ($UpdatedRules -notcontains $Rule) {
        throw "Gitignore-Regel fehlt nach Merge: $Rule"
    }
}
Write-Host 'GITIGNORE MERGE: PASS' -ForegroundColor Green
Write-Host "`n=== 10. REPAIR POWERSHELL SCRIPT ===" -ForegroundColor Cyan
$SourceScriptHashBefore = Get-SHA256 -Path $ScriptSource
Copy-Item `
    -LiteralPath $ScriptSource `
    -Destination $ScriptTarget `
    -Force
$TargetScriptHashAfter = Get-SHA256 -Path $ScriptTarget
if ($SourceScriptHashBefore -ne $TargetScriptHashAfter) {
    throw 'Hashprüfung des reparierten PowerShell-Skripts fehlgeschlagen.'
}
$TargetSyntaxErrors = @(
    Test-PowerShellSyntax -Path $ScriptTarget
)
if ($TargetSyntaxErrors.Count -gt 0) {
    throw 'Die reparierte Zieldatei enthält Syntaxfehler.'
}
Write-Host 'SCRIPT COPY HASH: PASS' -ForegroundColor Green
Write-Host 'SCRIPT SYNTAX:    PASS' -ForegroundColor Green
Write-Host "`n=== 11. FINAL PRE-DELETE CHECK ===" -ForegroundColor Cyan
if ((Get-Item -LiteralPath $IndexSource).Length -ne 0) {
    throw 'index (2).html ist vor dem Löschen nicht mehr leer.'
}
if ((Get-SHA256 -Path $ScriptSource) -ne (Get-SHA256 -Path $ScriptTarget)) {
    throw 'PowerShell-Quell- und Zieldatei stimmen nicht überein.'
}
foreach ($Rule in $SourceRules) {
    if (
        (Get-Content -LiteralPath $GitIgnoreTarget) -notcontains $Rule
    ) {
        throw "Gitignore-Regel nicht bestätigt: $Rule"
    }
}
Write-Host 'FINAL PRE-DELETE CHECK: PASS' -ForegroundColor Green
Write-Host "`n=== 12. REMOVE RESOLVED DUPLICATES ===" -ForegroundColor Cyan
$ResolvedDuplicates = @(
    $GitIgnoreSource,
    $ScriptSource,
    $IndexSource
)
foreach ($Path in $ResolvedDuplicates) {
    Remove-Item -LiteralPath $Path -Force
    if (Test-Path -LiteralPath $Path) {
        throw "Datei konnte nicht entfernt werden: $Path"
    }
    Write-Host "REMOVED: $Path" -ForegroundColor Green
}
Write-Host "`n=== 13. POST-REPAIR VALIDATION ===" -ForegroundColor Cyan
if ((Get-Item -LiteralPath $ScriptTarget).Length -eq 0) {
    throw 'New-TechArticleIndexes.ps1 ist nach der Reparatur leer.'
}
$PostSyntaxErrors = @(
    Test-PowerShellSyntax -Path $ScriptTarget
)
if ($PostSyntaxErrors.Count -gt 0) {
    throw 'Syntaxprüfung nach Reparatur fehlgeschlagen.'
}
git diff --check
if ($LASTEXITCODE -ne 0) {
    throw 'git diff --check ist nach der Reparatur fehlgeschlagen.'
}
Write-Host 'POST-REPAIR SYNTAX: PASS' -ForegroundColor Green
Write-Host 'POST-REPAIR DIFF:   PASS' -ForegroundColor Green
Write-Host "`n=== FINAL GIT STATUS ===" -ForegroundColor Cyan
git status --short --branch
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host ' REPAIR COMPLETE' -ForegroundColor Green
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "Backup   : $BackupRoot"
Write-Host "Manifest : $ManifestPath"
Write-Host 'Git add/commit/push: NICHT AUSGEFÜHRT'
