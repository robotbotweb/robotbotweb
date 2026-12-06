<#
.SYNOPSIS
    Configure la page de telechargement (docs/) pour un compte GitHub et la version courante.

.DESCRIPTION
    Met a jour docs/release.js (utilisateur, version, taille, SHA-256, date) et les
    liens absolus de docs/index.html (GitHub, GitHub Pages, og:url, og:image).

    Sans -Version / -Size / -Sha256, les valeurs sont lues depuis dist/robotbotweb.exe
    quand il existe. Sinon les valeurs actuelles de release.js sont conservees.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User monpseudo

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User monpseudo -Version 1.0.1
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$User,

    [string]$Version,
    [string]$Size,
    [string]$Sha256,
    [string]$Date
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$releasePath = Join-Path $PSScriptRoot "release.js"
$indexPath = Join-Path $PSScriptRoot "index.html"
$exePath = Join-Path (Join-Path $repoRoot "dist") "robotbotweb.exe"

if (-not (Test-Path -LiteralPath $releasePath)) { throw "docs/release.js introuvable." }
if (-not (Test-Path -LiteralPath $indexPath)) { throw "docs/index.html introuvable." }

$User = $User.Trim().TrimStart("@")
if ($User -notmatch '^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?$') {
    throw "Nom d'utilisateur GitHub invalide : '$User'. Utilise uniquement des lettres, chiffres et tirets."
}

$release = [IO.File]::ReadAllText($releasePath)
$html = [IO.File]::ReadAllText($indexPath)

function Get-Field([string]$Text, [string]$Name) {
    $m = [regex]::Match($Text, '(?m)^\s*' + [regex]::Escape($Name) + ':\s*"([^"]*)"')
    if (-not $m.Success) { throw "Champ '$Name' introuvable dans release.js." }
    return $m.Groups[1].Value
}

function Set-Field([string]$Text, [string]$Name, [string]$Value) {
    $pattern = '(?m)^(\s*' + [regex]::Escape($Name) + ':\s*")[^"]*(")'
    if ($Text -notmatch $pattern) { throw "Champ '$Name' introuvable dans release.js." }
    return [regex]::Replace($Text, $pattern, ('${1}' + $Value + '${2}'))
}

if (-not $Version) { $Version = Get-Field $release "version" }
$Version = $Version.Trim().TrimStart("v")

if (Test-Path -LiteralPath $exePath) {
    if (-not $Sha256) {
        $Sha256 = (Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash.ToLowerInvariant()
    }
    if (-not $Size) {
        $mo = (Get-Item -LiteralPath $exePath).Length / 1MB
        $Size = "{0:0} Mo" -f $mo
    }
}

if (-not $Sha256) { $Sha256 = Get-Field $release "sha256" }
$Sha256 = $Sha256.Trim().ToLowerInvariant()
if ($Sha256 -notmatch '^[0-9a-f]{64}$') {
    throw "Empreinte SHA-256 invalide (64 caracteres hexadecimaux attendus)."
}

if (-not $Size) { $Size = Get-Field $release "size" }
if (-not $Date) {
    $Date = (Get-Date).ToString("d MMMM yyyy", [Globalization.CultureInfo]::GetCultureInfo("fr-FR"))
}

$release = Set-Field $release "user" $User
$release = Set-Field $release "version" $Version
$release = Set-Field $release "size" $Size
$release = Set-Field $release "sha256" $Sha256
$release = Set-Field $release "date" $Date

$repoBase = "https://github.com/$User/robotbotweb"
$pagesBase = "https://$User.github.io/robotbotweb"

$html = [regex]::Replace($html, 'https://github\.com/[A-Za-z0-9_.-]+/robotbotweb', $repoBase)
$html = [regex]::Replace($html, 'https://[A-Za-z0-9_.-]+\.github\.io/robotbotweb', $pagesBase)
$html = [regex]::Replace($html, '(data-rb="version">)[^<]*(<)', ('${1}v' + $Version + '${2}'))
$html = [regex]::Replace($html, '(data-rb="size">)[^<]*(<)', ('${1}' + $Size + '${2}'))
$html = [regex]::Replace($html, '(data-rb="date">)[^<]*(<)', ('${1}' + $Date + '${2}'))
$html = [regex]::Replace($html, '(<code id="shaValue" data-rb="sha">)[^<]*(</code>)', ('${1}' + $Sha256 + '${2}'))

$utf8 = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($releasePath, $release, $utf8)
[IO.File]::WriteAllText($indexPath, $html, $utf8)

Write-Host ""
Write-Host "Page configuree" -ForegroundColor Cyan
Write-Host "  depot    : $repoBase" -ForegroundColor DarkGray
Write-Host "  site     : $pagesBase/" -ForegroundColor DarkGray
Write-Host "  version  : v$Version" -ForegroundColor DarkGray
Write-Host "  taille   : $Size" -ForegroundColor DarkGray
Write-Host "  sha256   : $Sha256" -ForegroundColor DarkGray
Write-Host "  publie   : $Date" -ForegroundColor DarkGray
Write-Host ""
Write-Host "Etape suivante :" -ForegroundColor Yellow
Write-Host "  1. cree la Release GitHub avec le tag v$Version" -ForegroundColor DarkGray
Write-Host "  2. attache dist\robotbotweb.exe et dist\robotbotweb.exe.sha256" -ForegroundColor DarkGray
Write-Host "  3. active GitHub Pages sur la branche main, dossier /docs" -ForegroundColor DarkGray
Write-Host ""
