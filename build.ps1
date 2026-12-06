#Requires -Version 5.1
<#
.SYNOPSIS
    Construit robotbotweb : telecharge Firefox ESR officiel, verifie son
    empreinte SHA-256, puis applique le profil et les policies durcies.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\build.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\build.ps1 -FirefoxVersion 153.8.0esr -Locale en-US
#>
[CmdletBinding()]
param(
    [string]$FirefoxVersion = "latest",
    [string]$Locale = "fr",
    [string]$OutputDir = "",
    [string]$LocalArchive,
    [switch]$ForceDownload,
    [switch]$SkipChecksum,
    [switch]$Package,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$RepoRoot   = $PSScriptRoot
$ConfigDir  = Join-Path $RepoRoot "config"
$CacheDir   = Join-Path $RepoRoot ".cache"
$MozillaBase = "https://ftp.mozilla.org/pub/firefox/releases"
$SevenZip    = Join-Path $RepoRoot "tools\7zr.exe"
$SevenZipSha256 = "256feca8e274e5da655e2a284fabafd9f554365eb164862089dacd4e8276d282"

# Tor Expert Bundle: official binary, pinned and verified at build time.
$TorVersion     = "16.0.3"
$TorBundleName  = "tor-expert-bundle-windows-x86_64-$TorVersion.tar.gz"
$TorBundleUrl   = "https://dist.torproject.org/torbrowser/$TorVersion/$TorBundleName"
$TorBundleSha256 = "b70cabe2b93b5b1fd144466e42afaabe7a1a470228912657b3b5776e9cb7a9f1"

# rcedit: replaces the Windows icon/version resources of firefox.exe so the
# taskbar, Alt-Tab and Task Manager show robotbotweb instead of Firefox.
$RceditUrl    = "https://github.com/electron/rcedit/releases/download/v2.0.0/rcedit-x64.exe"
$RceditSha256 = "3e7801db1a5edbec91b49a24a094aad776cb4515488ea5a4ca2289c400eade2a"

if (-not $OutputDir) { $OutputDir = Join-Path $RepoRoot "build\robotbotweb" }

function Write-Step([string]$Message) {
    Write-Host ""
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Write-Ok([string]$Message) {
    Write-Host "    [ok] $Message" -ForegroundColor Green
}

function Write-Warn2([string]$Message) {
    Write-Host "    [!]  $Message" -ForegroundColor Yellow
}

function Resolve-FirefoxVersion([string]$Requested) {
    if ($Requested -and $Requested -ne "latest") { return $Requested }
    Write-Step "Resolution de la derniere version Firefox ESR"
    $meta = Invoke-RestMethod -Uri "https://product-details.mozilla.org/1.0/firefox_versions.json" -UseBasicParsing
    $version = [string]$meta.FIREFOX_ESR
    if (-not $version) { throw "Impossible de determiner FIREFOX_ESR depuis product-details.mozilla.org." }
    Write-Ok "Firefox ESR = $version"
    return $version
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -Path $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Assert-ExpectedHash([string]$FilePath, [string]$Version, [string]$LocaleCode, [string]$FileName) {
    $sumsPath = Join-Path $CacheDir ("SHA256SUMS-" + $Version)
    $sumsUrl  = "$MozillaBase/$Version/SHA256SUMS"

    if ($SkipChecksum) {
        Write-Warn2 "Verification SHA-256 ignoree (-SkipChecksum)."
        return
    }

    if (-not (Test-Path $sumsPath)) {
        Write-Step "Telechargement des empreintes SHA-256 officielles"
        Invoke-WebRequest -Uri $sumsUrl -OutFile $sumsPath -UseBasicParsing
    }

    $relative = "win64/$LocaleCode/$FileName"
    $expected = $null
    foreach ($line in Get-Content -Path $sumsPath) {
        if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
            if ($matches[2].Trim() -eq $relative) {
                $expected = $matches[1].ToLowerInvariant()
                break
            }
        }
    }

    if (-not $expected) {
        throw "Empreinte introuvable pour '$relative' dans $sumsUrl. Utilise -SkipChecksum uniquement si tu as verifie l'archive autrement."
    }

    $actual = Get-Sha256 $FilePath
    if ($actual -ne $expected) {
        throw "SHA-256 invalide pour l'installeur Firefox. Attendu: $expected ; obtenu: $actual"
    }
    Write-Ok "SHA-256 verifie ($actual)"
}

function Assert-SevenZip {
    if (-not (Test-Path $SevenZip)) {
        throw "tools/7zr.exe est manquant. Il est necessaire pour extraire le paquet Firefox sans l'installer."
    }
    $actual = Get-Sha256 $SevenZip
    if ($actual -ne $SevenZipSha256) {
        throw "tools/7zr.exe ne correspond pas a l'empreinte attendue (obtenu: $actual). Reclone le depot."
    }
}

function Expand-FirefoxPackage([string]$PackagePath, [string]$Destination) {
    # Mozilla's Windows MSI/EXE installers are 7-Zip self-extracting packages.
    # 7zr extracts the payload; nothing is written to the registry or Program Files.
    if (-not (Test-Path $Destination)) { New-Item -ItemType Directory -Path $Destination -Force | Out-Null }
    & $SevenZip x $PackagePath "-o$Destination" -y | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "7zr a echoue avec le code $LASTEXITCODE pendant l'extraction."
    }
}

function Install-TorBundle([string]$FirefoxDir) {
    $bundlePath = Join-Path $CacheDir $TorBundleName
    if (-not (Test-Path $bundlePath)) {
        Write-Step "Telechargement du bundle Tor $TorVersion"
        Write-Host "    $TorBundleUrl"
        $oldProgress = $ProgressPreference
        $ProgressPreference = "SilentlyContinue"
        try {
            Invoke-WebRequest -Uri $TorBundleUrl -OutFile $bundlePath -UseBasicParsing
        }
        finally {
            $ProgressPreference = $oldProgress
        }
    }

    $actual = Get-Sha256 $bundlePath
    if ($actual -ne $TorBundleSha256) {
        throw "SHA-256 invalide pour le bundle Tor. Attendu: $TorBundleSha256 ; obtenu: $actual"
    }
    Write-Ok "SHA-256 Tor verifie ($actual)"

    # bsdtar is shipped with Windows 10 1803+ and handles .tar.gz correctly.
    $tarExe = Join-Path $env:WINDIR "System32\tar.exe"
    if (-not (Test-Path $tarExe)) {
        throw "tar.exe est introuvable. Windows 10 version 1803 ou plus recent est requis pour extraire le bundle Tor."
    }

    $extract = Join-Path ([IO.Path]::GetTempPath()) ("robotbotweb-tor-" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $extract | Out-Null
    try {
        & $tarExe -xzf $bundlePath -C $extract
        if ($LASTEXITCODE -ne 0) {
            throw "Extraction du bundle Tor echouee (tar code $LASTEXITCODE)."
        }

        $torExe = Join-Path $extract "tor\tor.exe"
        $geoip  = Join-Path $extract "data\geoip"
        $geoip6 = Join-Path $extract "data\geoip6"
        if (-not (Test-Path $torExe)) { throw "tor.exe introuvable dans le bundle Tor." }

        $torDest = Join-Path $FirefoxDir "tor"
        if (Test-Path $torDest) { Remove-Item -Path $torDest -Recurse -Force }
        New-Item -ItemType Directory -Path $torDest | Out-Null

        Copy-Item -Path $torExe -Destination (Join-Path $torDest "tor.exe") -Force
        if (Test-Path $geoip)  { Copy-Item -Path $geoip  -Destination (Join-Path $torDest "geoip") -Force }
        if (Test-Path $geoip6) { Copy-Item -Path $geoip6 -Destination (Join-Path $torDest "geoip6") -Force }

        @(
            "tor_version=$TorVersion",
            "source=$TorBundleUrl",
            "sha256=$TorBundleSha256"
        ) | Set-Content -Path (Join-Path $torDest "VERSION") -Encoding ASCII

        Write-Ok "Tor $TorVersion integre : $torDest"
    }
    finally {
        if (Test-Path $extract) {
            Remove-Item -Path $extract -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Install-AutoConfig([string]$FirefoxDir) {
    $prefDir = Join-Path $FirefoxDir "defaults\pref"
    if (-not (Test-Path $prefDir)) { New-Item -ItemType Directory -Path $prefDir -Force | Out-Null }
    Copy-Item -Path (Join-Path $ConfigDir "autoconfig.js") -Destination (Join-Path $prefDir "autoconfig.js") -Force
    Copy-Item -Path (Join-Path $ConfigDir "robotbotweb.cfg") -Destination (Join-Path $FirefoxDir "robotbotweb.cfg") -Force
    Write-Ok "AutoConfig installe (bouton Tor)"
}

function Update-FirefoxBranding([string]$FirefoxDir) {
    $brand = "robotbotweb"
    $omni = Join-Path $FirefoxDir "browser\omni.ja"
    if (-not (Test-Path $omni)) { throw "browser/omni.ja introuvable : $omni" }

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    function Get-ZipText($Zip, [string]$Name) {
        $entry = $Zip.GetEntry($Name)
        if (-not $entry) { return $null }
        $reader = New-Object System.IO.StreamReader($entry.Open(), [Text.Encoding]::UTF8)
        try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
    }

    function Set-ZipText($Zip, [string]$Name, [string]$Text) {
        $entry = $Zip.GetEntry($Name)
        if ($entry) { $entry.Delete() }
        $entry = $Zip.CreateEntry($Name, [IO.Compression.CompressionLevel]::Optimal)
        $stream = $entry.Open()
        $writer = New-Object System.IO.StreamWriter($stream, (New-Object System.Text.UTF8Encoding($false)))
        try { $writer.Write($Text) } finally { $writer.Dispose() }
    }

    function Set-ZipFile($Zip, [string]$Name, [string]$SourcePath) {
        $bytes = [IO.File]::ReadAllBytes($SourcePath)
        $entry = $Zip.GetEntry($Name)
        if ($entry) { $entry.Delete() }
        $entry = $Zip.CreateEntry($Name, [IO.Compression.CompressionLevel]::Optimal)
        $stream = $entry.Open()
        try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
    }

    $assets = Join-Path $RepoRoot "assets"
    if (-not (Test-Path $assets)) { throw "assets/ introuvable. Lance tools/make-logo.ps1 pour generer le logo." }

    $imageMap = @{
        "chrome/browser/content/branding/icon16.png"             = "icon16.png"
        "chrome/browser/content/branding/icon32.png"             = "icon32.png"
        "chrome/browser/content/branding/icon48.png"             = "icon48.png"
        "chrome/browser/content/branding/icon64.png"             = "icon64.png"
        "chrome/browser/content/branding/icon128.png"            = "icon128.png"
        "chrome/browser/content/branding/about-logo.png"         = "icon192.png"
        "chrome/browser/content/branding/about-logo@2x.png"      = "icon384.png"
        "chrome/browser/content/branding/about-logo-private.png" = "icon192.png"
        "chrome/browser/content/branding/about-logo-private@2x.png" = "icon384.png"
        "chrome/browser/content/branding/about.png"              = "about.png"
        "chrome/browser/content/branding/about-logo.svg"         = "about-logo.svg"
        "chrome/browser/content/branding/about-wordmark.svg"     = "about-wordmark.svg"
        "chrome/browser/content/branding/firefox-wordmark.svg"   = "firefox-wordmark.svg"
    }

    $trademark = "robotbotweb est base sur Mozilla Firefox (MPL 2.0). Projet non affilie a Mozilla."
    $newTabPage = Join-Path $ConfigDir "about-newtab.html"
    if (-not (Test-Path $newTabPage)) { throw "config/about-newtab.html introuvable." }
    $zip = [IO.Compression.ZipFile]::Open($omni, [IO.Compression.ZipArchiveMode]::Update)
    try {
        $names = @($zip.Entries | ForEach-Object { $_.FullName })
        $patched = 0

        foreach ($name in $names) {
            # Localized brand strings.
            if ($name -match '^chrome/[^/]+/locale/branding/brand\.properties$') {
                $text = Get-ZipText $zip $name
                if ($null -ne $text) {
                    $text = [Regex]::Replace($text, '(?m)^(brandShorterName\s*=\s*).*$', ('${1}' + $brand))
                    $text = [Regex]::Replace($text, '(?m)^(brandShortName\s*=\s*).*$',   ('${1}' + $brand))
                    $text = [Regex]::Replace($text, '(?m)^(brandFullName\s*=\s*).*$',    ('${1}' + $brand))
                    Set-ZipText $zip $name $text
                    $patched++
                }
                continue
            }

            if ($name -match '^localization/[^/]+/branding/brand\.ftl$') {
                $text = Get-ZipText $zip $name
                if ($null -ne $text) {
                    $text = [Regex]::Replace($text, '(?m)^(-brand-(?:shorter-name|short-name|shortcut-name|full-name|product-name)\s*=\s*).*$', ('${1}' + $brand))
                    $text = [Regex]::Replace($text, '(?m)^(-vendor-short-name\s*=\s*).*$', ('${1}' + $brand))
                    $text = [Regex]::Replace($text, '(?m)^(trademarkInfo\s*=\s*).*$', ('${1}' + $trademark))
                    Set-ZipText $zip $name $text
                    $patched++
                }
                continue
            }

            if ($imageMap.ContainsKey($name)) {
                $source = Join-Path $assets $imageMap[$name]
                if (Test-Path $source) {
                    Set-ZipFile $zip $name $source
                    $patched++
                }
                else {
                    Write-Warn2 "Asset manquant : $source"
                }
                continue
            }

            # Replace the built-in New Tab / Home page with the local start page.
            # The address bar then stays clean (about:newtab), with no file:// path.
            if ($name -match '^chrome/browser/builtin-addons/newtab/prerendered/activity-stream(-noscripts|-debug)?\.html$') {
                Set-ZipFile $zip $name $newTabPage
                $patched++
            }
        }
    }
    finally {
        $zip.Dispose()
    }
    Write-Ok "Branding Firefox applique ($patched entrees)"

    # Disable the bundled crash reporter at the application level too.
    $appIni = Join-Path $FirefoxDir "application.ini"
    if (Test-Path $appIni) {
        $lines = @(Get-Content -Path $appIni)
        $inCrash = $false
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^\[') {
                $inCrash = ($lines[$i] -match '^\[Crash Reporter\]')
            }
            elseif ($inCrash -and $lines[$i] -match '^Enabled=') {
                $lines[$i] = 'Enabled=0'
            }
        }
        [IO.File]::WriteAllLines($appIni, $lines, (New-Object System.Text.ASCIIEncoding))
        Write-Ok "Crash reporter applicatif desactive"
    }
}

function Set-FirefoxIcon([string]$FirefoxDir) {
    $icon = Join-Path $RepoRoot "assets\robotbotweb.ico"
    if (-not (Test-Path $icon)) { throw "assets/robotbotweb.ico introuvable. Lance tools/make-logo.ps1." }

    $rcedit = Join-Path $CacheDir "rcedit-x64.exe"
    if (-not (Test-Path $rcedit)) {
        Write-Step "Telechargement de rcedit (icone de la barre des taches)"
        Write-Host "    $RceditUrl"
        $oldProgress = $ProgressPreference
        $ProgressPreference = "SilentlyContinue"
        try {
            Invoke-WebRequest -Uri $RceditUrl -OutFile $rcedit -UseBasicParsing
        }
        finally {
            $ProgressPreference = $oldProgress
        }
    }

    $actual = Get-Sha256 $rcedit
    if ($actual -ne $RceditSha256) {
        throw "SHA-256 invalide pour rcedit. Attendu: $RceditSha256 ; obtenu: $actual"
    }
    Write-Ok "SHA-256 rcedit verifie ($actual)"

    $exe = Join-Path $FirefoxDir "firefox.exe"
    if (-not (Test-Path $exe)) { throw "firefox.exe introuvable : $exe" }

    & $rcedit $exe `
        "--set-icon" $icon `
        "--set-version-string" "FileDescription" "robotbotweb" `
        "--set-version-string" "ProductName" "robotbotweb"
    if ($LASTEXITCODE -ne 0) {
        throw "rcedit a echoue avec le code $LASTEXITCODE pendant la pose de l'icone."
    }
    Write-Ok "Icone robotbotweb posee sur firefox.exe (barre des taches)"
}

function New-RobotbotwebLauncher([string]$DestRoot) {
    $csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    if (-not (Test-Path $csc)) {
        $csc = Join-Path $env:WINDIR "Microsoft.NET\Framework\v4.0.30319\csc.exe"
    }
    if (-not (Test-Path $csc)) {
        throw "csc.exe (.NET Framework 4.x) introuvable : impossible de compiler robotbotweb.exe."
    }

    $source = Join-Path $RepoRoot "tools\Launcher.cs"
    $icon = Join-Path $RepoRoot "assets\robotbotweb.ico"
    if (-not (Test-Path $source)) { throw "tools/Launcher.cs introuvable." }
    if (-not (Test-Path $icon))   { throw "assets/robotbotweb.ico introuvable. Lance tools/make-logo.ps1." }

    $exe = Join-Path $DestRoot "robotbotweb.exe"
    & $csc /nologo /target:winexe /optimize+ /platform:anycpu `
        "/win32icon:$icon" "/out:$exe" `
        /reference:System.dll /reference:System.Windows.Forms.dll $source
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $exe)) {
        throw "Compilation du lanceur echouee (csc code $LASTEXITCODE)."
    }
    Write-Ok "Lanceur compile : $exe"

    Copy-Item -Path $exe -Destination (Join-Path $RepoRoot "robotbotweb.exe") -Force
    Write-Ok "Lanceur copie a la racine du depot"
}

function New-Launcher([string]$DestRoot) {
    $launchCmd = @'
@echo off
setlocal
set "HERE=%~dp0"
if exist "%HERE%robotbotweb.exe" (
  start "" "%HERE%robotbotweb.exe" %*
) else (
  set "MOZ_CRASHREPORTER_DISABLE=1"
  set "MOZ_CRASHREPORTER=0"
  start "" "%HERE%firefox\firefox.exe" -profile "%HERE%profile" %*
)
endlocal
'@
    $launchCmd | Set-Content -Path (Join-Path $DestRoot "launch.cmd") -Encoding ASCII

    # Optional Windows shortcut: no console window on double-click.
    try {
        $ws = New-Object -ComObject WScript.Shell
        $lnkPath = Join-Path $DestRoot "robotbotweb.lnk"
        $launcher = Join-Path $DestRoot "robotbotweb.exe"
        $target = if (Test-Path $launcher) { $launcher } else { Join-Path $DestRoot "firefox\firefox.exe" }
        $sc = $ws.CreateShortcut($lnkPath)
        $sc.TargetPath       = $target
        $sc.Arguments        = ""
        $sc.WorkingDirectory = $DestRoot
        $sc.IconLocation     = $target + ",0"
        $sc.Description      = "robotbotweb - navigateur prive"
        $sc.WindowStyle      = 1
        $sc.Save()
        Write-Ok "Raccourci cree : $lnkPath"
    }
    catch {
        Write-Warn2 "Raccourci .lnk non cree (COM indisponible) : $($_.Exception.Message)"
    }
}

# ---------------------------------------------------------------------------
# 0. Sanity checks
# ---------------------------------------------------------------------------
if (-not (Test-Path (Join-Path $ConfigDir "user.js")))       { throw "config/user.js introuvable." }
if (-not (Test-Path (Join-Path $ConfigDir "policies.json"))) { throw "config/policies.json introuvable." }
if (-not (Test-Path (Join-Path $ConfigDir "autoconfig.js"))) { throw "config/autoconfig.js introuvable." }
if (-not (Test-Path (Join-Path $ConfigDir "robotbotweb.cfg"))) { throw "config/robotbotweb.cfg introuvable." }
Assert-SevenZip
if (-not (Test-Path $CacheDir)) { New-Item -ItemType Directory -Path $CacheDir | Out-Null }

if (-not [IO.Path]::IsPathRooted($OutputDir)) { $OutputDir = Join-Path $RepoRoot $OutputDir }
$OutputDir = [IO.Path]::GetFullPath($OutputDir)

Write-Host "robotbotweb build" -ForegroundColor Magenta
Write-Host "  sortie : $OutputDir"
Write-Host "  locale : $Locale"

# ---------------------------------------------------------------------------
# 1. Resolve version + URLs
# ---------------------------------------------------------------------------
$ResolvedVersion = Resolve-FirefoxVersion $FirefoxVersion
# Mozilla ne publie plus d'archives .zip pour Windows : on utilise le MSI officiel
# et on l'extrait en "administrative install" (aucune installation systeme).
$ArchiveName = "Firefox Setup $ResolvedVersion.msi"
$ArchiveUrl  = "$MozillaBase/$ResolvedVersion/win64/$Locale/" + [Uri]::EscapeDataString($ArchiveName)

$archivePath = $null
if ($LocalArchive) {
    if (-not (Test-Path $LocalArchive)) { throw "Archive locale introuvable : $LocalArchive" }
    $archivePath = (Resolve-Path $LocalArchive).Path
    Write-Step "Archive locale : $archivePath"
} else {
    $archivePath = Join-Path $CacheDir "$ResolvedVersion-$Locale-FirefoxSetup.msi"
}

if ($DryRun) {
    Write-Step "Dry run"
    Write-Host "  version : $ResolvedVersion"
    Write-Host "  archive : $ArchiveUrl"
    Write-Host "  SHA256  : $MozillaBase/$ResolvedVersion/SHA256SUMS"
    Write-Ok "OK (aucun fichier ecrit)"
    return
}

# ---------------------------------------------------------------------------
# 2. Download (unless local / cached)
# ---------------------------------------------------------------------------
if ($LocalArchive) {
    Assert-ExpectedHash -FilePath $archivePath -Version $ResolvedVersion -LocaleCode $Locale -FileName $ArchiveName
}
elseif ((Test-Path $archivePath) -and -not $ForceDownload) {
    Write-Step "Installeur deja en cache"
    Write-Ok $archivePath
    Assert-ExpectedHash -FilePath $archivePath -Version $ResolvedVersion -LocaleCode $Locale -FileName $ArchiveName
}
else {
    Write-Step "Telechargement de Firefox ESR $ResolvedVersion ($Locale)"
    Write-Host "    $ArchiveUrl"
    $oldProgress = $ProgressPreference
    $ProgressPreference = "SilentlyContinue"
    try {
        Invoke-WebRequest -Uri $ArchiveUrl -OutFile $archivePath -UseBasicParsing
    }
    finally {
        $ProgressPreference = $oldProgress
    }
    Write-Ok "Installeur telecharge : $archivePath"
    Assert-ExpectedHash -FilePath $archivePath -Version $ResolvedVersion -LocaleCode $Locale -FileName $ArchiveName
}

# ---------------------------------------------------------------------------
# 3. Extract
# ---------------------------------------------------------------------------
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ("robotbotweb-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot | Out-Null

try {
    Write-Step "Extraction du paquet Firefox (7z)"
    $extractDir = Join-Path $tempRoot "extract"
    Expand-FirefoxPackage -PackagePath $archivePath -Destination $extractDir

    $firefoxExe = Get-ChildItem -Path $extractDir -Filter "firefox.exe" -Recurse -File |
        Select-Object -First 1
    if (-not $firefoxExe) {
        throw "Paquet inattendu : firefox.exe introuvable apres extraction."
    }
    $extractedFirefox = $firefoxExe.Directory.FullName
    Write-Ok "Paquet extrait"

    # -----------------------------------------------------------------------
    # 4. Prepare output (preserve profile, replace engine)
    # -----------------------------------------------------------------------
    $running = Get-Process -Name "firefox" -ErrorAction SilentlyContinue
    if ($running) {
        throw "Firefox est en cours d'execution. Ferme toutes les fenetres Firefox puis relance le build (le dossier firefox/ doit pouvoir etre remplace)."
    }

    $firefoxDest = Join-Path $OutputDir "firefox"
    $profileDest = Join-Path $OutputDir "profile"

    if (Test-Path $firefoxDest) {
        Write-Step "Remplacement de l'ancien moteur Firefox"
        Remove-Item -Path $firefoxDest -Recurse -Force
    }
    if (-not (Test-Path $OutputDir))   { New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null }
    if (-not (Test-Path $profileDest)) { New-Item -ItemType Directory -Path $profileDest -Force | Out-Null }

    Move-Item -Path $extractedFirefox -Destination $firefoxDest
    Write-Ok "Moteur installe : $firefoxDest"

    Update-FirefoxBranding $firefoxDest
    Set-FirefoxIcon $firefoxDest

    # -----------------------------------------------------------------------
    # 4b. Integrate Tor + AutoConfig
    # -----------------------------------------------------------------------
    Install-TorBundle $firefoxDest
    Install-AutoConfig $firefoxDest

    # -----------------------------------------------------------------------
    # 5. Apply config
    # -----------------------------------------------------------------------
    $distributionDir = Join-Path $firefoxDest "distribution"
    if (-not (Test-Path $distributionDir)) { New-Item -ItemType Directory -Path $distributionDir | Out-Null }

    Copy-Item -Path (Join-Path $ConfigDir "policies.json") -Destination (Join-Path $distributionDir "policies.json") -Force
    Copy-Item -Path (Join-Path $ConfigDir "distribution.ini") -Destination (Join-Path $distributionDir "distribution.ini") -Force
    Copy-Item -Path (Join-Path $ConfigDir "user.js") -Destination (Join-Path $profileDest "user.js") -Force

    # The start page is embedded in Firefox (about:newtab); remove the old
    # file:// home page left over by previous builds.
    $staleHome = Join-Path $OutputDir "home.html"
    if (Test-Path $staleHome) { Remove-Item -Path $staleHome -Force }

    # Validate JSON early, so a typo fails the build instead of silently disabling policies.
    Get-Content -Raw -Path (Join-Path $distributionDir "policies.json") | ConvertFrom-Json | Out-Null
    Write-Ok "policies.json valide"
    Write-Ok "user.js applique au profil"

    $hash = Get-Sha256 $archivePath
    $meta = @(
        "robotbotweb",
        "firefox_version=$ResolvedVersion",
        "locale=$Locale",
        "archive=$ArchiveName",
        "sha256=$hash",
        "branding=robotbotweb",
        "icon=robotbotweb.ico",
        "homepage=about:newtab",
        "tor_version=$TorVersion",
        "tor_sha256=$TorBundleSha256",
        "built_utc=$([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))"
    )
    $meta | Set-Content -Path (Join-Path $OutputDir "VERSION") -Encoding ASCII
    Write-Ok "VERSION ecrit"

    New-RobotbotwebLauncher $OutputDir
    New-Launcher $OutputDir

    if ($Package) {
        Write-Step "Creation du livrable unique"
        & (Join-Path $RepoRoot "package.ps1") -SourceDir $OutputDir
    }
}
finally {
    if (Test-Path $tempRoot) {
        Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Step "Termine"
if ($Package) {
    Write-Host "Livrable unique : $RepoRoot\dist\robotbotweb.exe" -ForegroundColor Green
    Write-Host "Somme SHA-256  : $RepoRoot\dist\robotbotweb.exe.sha256" -ForegroundColor DarkGray
}
else {
    Write-Host "Lance (dev) : $OutputDir\robotbotweb.exe" -ForegroundColor Green
    Write-Host "      ou double-clique : $OutputDir\robotbotweb.lnk" -ForegroundColor Green
    Write-Host "      (raccourci racine : $RepoRoot\robotbotweb.exe)" -ForegroundColor Green
    Write-Host "Livrable unique : powershell -ExecutionPolicy Bypass -File .\build.ps1 -Package" -ForegroundColor Yellow
}
Write-Host "Verifie ensuite about:policies et about:telemetry dans le navigateur." -ForegroundColor DarkGray
