#requires -Version 7.0

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$Root = 'C:\corecraftgenesis-github'
$RelativeFile = 'shop/labels/determinism/index.html'
$File = Join-Path $Root $RelativeFile

Set-Location $Root

Write-Host "`n=== DETERMINISM SPREADSHOP REPAIR ===" -ForegroundColor Cyan

if (-not (Test-Path -LiteralPath $File -PathType Leaf)) {
    throw "Datei nicht gefunden: $File"
}

# Aktuellen fehlerhaften Arbeitsstand sichern
$Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Backup = "$File.failed-$Timestamp"

Copy-Item -LiteralPath $File -Destination $Backup -Force
Write-Host "Backup: $Backup" -ForegroundColor DarkGray

# Nicht committete Teiländerungen entfernen.
# Commit 6dd71be bleibt erhalten.
git restore --worktree -- $RelativeFile

if ($LASTEXITCODE -ne 0) {
    throw 'git restore: FAIL'
}

Write-Host 'WORKTREE RESTORE: PASS' -ForegroundColor Green

$Content = [System.IO.File]::ReadAllText(
    $File,
    [System.Text.Encoding]::UTF8
)

# Basis prüfen
if (-not $Content.Contains('Determinism Shop öffnen')) {
    throw 'Der bereits commitete Determinism-Shop-Button wurde nicht gefunden.'
}

if (-not $Content.Contains('https://determinism.myspreadshop.com/')) {
    throw 'Determinism Spreadshop URL wurde nicht gefunden.'
}

if ($Content.Contains('id="myShop"')) {
    throw 'myShop existiert bereits unerwartet.'
}

if ($Content.Contains("shopName: 'determinism'")) {
    throw 'Spreadshop-Konfiguration existiert bereits unerwartet.'
}

Write-Host 'PRECHECK: PASS' -ForegroundColor Green

# ============================================================
# SHOP-BUTTON DURCH myShop-CONTAINER ERSETZEN
# ============================================================

$Pattern = '(?s)<a\s+class="button button-primary"\s+' +
    'href="https://determinism\.myspreadshop\.com/"\s+' +
    'target="_blank"\s+' +
    'rel="noopener noreferrer"\s*>\s*' +
    'Determinism Shop öffnen\s*</a>'

$Matches = [regex]::Matches($Content, $Pattern)

if ($Matches.Count -ne 1) {
    throw "Shop-Button nicht eindeutig gefunden. Treffer: $($Matches.Count)"
}

$ShopContainer = @'
<div id="myShop" class="spreadshop-window">
          Spreadshop wird geladen...
        </div>
'@

$Content = [regex]::Replace(
    $Content,
    $Pattern,
    $ShopContainer,
    1
)

Write-Host 'myShop CONTAINER: PASS' -ForegroundColor Green

# ============================================================
# SPREADSHOP JAVASCRIPT
# ============================================================

$BackNav = '<!-- CCG-LABEL-BACK-NAV -->'

if (-not $Content.Contains($BackNav)) {
    throw 'CCG-LABEL-BACK-NAV wurde nicht gefunden.'
}

$Scripts = @'
<!-- DETERMINISM SPREADSHOP EMBED START -->
<script>
var spread_shop_config = {
  shopName: 'determinism',
  prefix: 'https://determinism.myspreadshop.com',
  baseId: 'myShop'
};
</script>

<script
  type="text/javascript"
  src="https://determinism.myspreadshop.com/js/shopclient.nocache.js">
</script>
<!-- DETERMINISM SPREADSHOP EMBED END -->

'@

$Content = $Content.Replace(
    $BackNav,
    $Scripts + $BackNav
)

Write-Host 'SPREADSHOP SCRIPT: PASS' -ForegroundColor Green

# ============================================================
# CSS
# ============================================================

if (-not $Content.Contains('</style>')) {
    throw '</style> wurde nicht gefunden.'
}

$Css = @'

/* DETERMINISM SPREADSHOP START */
.spreadshop-window {
  width: 100%;
  min-height: 760px;
  margin-top: 32px;
}

#myShop {
  min-height: 760px;
  color: #f4f6f8;
  background: #050607;
  color-scheme: dark;
}

#myShop,
#myShop * {
  font-family:
    Inter,
    system-ui,
    -apple-system,
    BlinkMacSystemFont,
    "Segoe UI",
    Arial,
    sans-serif;
}
/* DETERMINISM SPREADSHOP END */
'@

$Content = $Content.Replace(
    '</style>',
    $Css + "`r`n</style>"
)

# Trailing whitespace beseitigen
$Content = [regex]::Replace(
    $Content,
    '[ \t]+(?=\r?$)',
    '',
    [System.Text.RegularExpressions.RegexOptions]::Multiline
)

$Content = $Content.TrimEnd() + "`r`n"

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

[System.IO.File]::WriteAllText(
    $File,
    $Content,
    $Utf8NoBom
)

Write-Host 'WRITE: PASS' -ForegroundColor Green

# ============================================================
# VALIDATION
# ============================================================

Write-Host "`n=== VALIDATION ===" -ForegroundColor Cyan

$Result = [System.IO.File]::ReadAllText(
    $File,
    [System.Text.Encoding]::UTF8
)

$MyShopCount = (
    [regex]::Matches(
        $Result,
        'id="myShop"'
    )
).Count

$ConfigCount = (
    [regex]::Matches(
        $Result,
        [regex]::Escape("shopName: 'determinism'")
    )
).Count

$Checks = [ordered]@{
    'myShop count = 1' =
        ($MyShopCount -eq 1)

    'Config count = 1' =
        ($ConfigCount -eq 1)

    'Spreadshop prefix' =
        $Result.Contains(
            "prefix: 'https://determinism.myspreadshop.com'"
        )

    'Shopclient' =
        $Result.Contains(
            'https://determinism.myspreadshop.com/js/shopclient.nocache.js'
        )

    'External button removed' =
        (-not $Result.Contains('Determinism Shop öffnen'))

    'Coming Soon removed' =
        (-not $Result.Contains('Explore determinism - Coming Soon'))

    'Back navigation retained' =
        $Result.Contains('<!-- CCG-LABEL-BACK-NAV -->')

    'dspSignature retained' =
        $Result.Contains('dspSignature entdecken')
}

$Failed = $false

foreach ($Check in $Checks.GetEnumerator()) {

    if ($Check.Value) {
        Write-Host "$($Check.Key): PASS" -ForegroundColor Green
    }
    else {
        Write-Host "$($Check.Key): FAIL" -ForegroundColor Red
        $Failed = $true
    }
}

if ($Failed) {
    throw 'VALIDATION: FAIL'
}

# ============================================================
# GIT CHECK
# ============================================================

Write-Host "`n=== GIT DIFF CHECK ===" -ForegroundColor Cyan

git diff --check -- $RelativeFile

if ($LASTEXITCODE -ne 0) {
    throw 'git diff --check: FAIL'
}

Write-Host 'git diff --check: PASS' -ForegroundColor Green

Write-Host "`n=== STATUS ===" -ForegroundColor Cyan
git status --short -- $RelativeFile

Write-Host "`n=== DIFF STAT ===" -ForegroundColor Cyan
git diff --stat -- $RelativeFile

Write-Host "`n=== RESULT ===" -ForegroundColor Cyan
Write-Host 'DETERMINISM SPREADSHOP EMBED: PASS' -ForegroundColor Green
Write-Host 'Nicht gestaged. Nicht committed. Nicht gepusht.' -ForegroundColor Yellow