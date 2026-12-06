#Requires -Version 5.1
<#
.SYNOPSIS
    Assemble le livrable unique dist\robotbotweb.exe (moteur + profil embarques).

.DESCRIPTION
    Prend le build portable produit par build.ps1, compresse le moteur Firefox
    et le template de profil dans un ZIP, puis compile tools/Packer.cs avec ce
    ZIP en ressource embarquee. Le resultat est un seul executable autonome.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\package.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\build.ps1 -Package
#>
[CmdletBinding()]
param(
    [string]$SourceDir = "",
    [string]$DistDir = "",
    [string]$Name = "robotbotweb.exe"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot  = $PSScriptRoot
$PackerSrc = Join-Path $RepoRoot "tools\Packer.cs"
$Icon      = Join-Path $RepoRoot "assets\robotbotweb.ico"
$CacheDir  = Join-Path $RepoRoot ".cache\package"

if (-not $SourceDir) { $SourceDir = Join-Path $RepoRoot "build\robotbotweb" }
if (-not $DistDir)   { $DistDir   = Join-Path $RepoRoot "dist" }

$SourceDir = [IO.Path]::GetFullPath($SourceDir)
$DistDir   = [IO.Path]::GetFullPath($DistDir)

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

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Add-ZipFileSafe(
    [IO.Compression.ZipArchive]$Zip,
    [string]$FilePath,
    [string]$EntryName
) {
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $Zip,
        $FilePath,
        $EntryName,
        [IO.Compression.CompressionLevel]::Optimal
    ) | Out-Null
}

function Add-Tree(
    [IO.Compression.ZipArchive]$Zip,
    [string]$Root,
    [string]$Prefix
) {
    $resolved = (Resolve-Path -LiteralPath $Root).Path.TrimEnd("\", "/")
    $rootLength = $resolved.Length + 1

    foreach ($file in Get-ChildItem -LiteralPath $resolved -Recurse -File -Force) {
        $relative = $file.FullName.Substring($rootLength).Replace("\", "/")
        $entryName = if ($Prefix) { "$Prefix/$relative" } else { $relative }
        Add-ZipFileSafe $Zip $file.FullName $entryName
    }

    foreach ($dir in Get-ChildItem -LiteralPath $resolved -Recurse -Directory -Force) {
        $children = @(Get-ChildItem -LiteralPath $dir.FullName -Force)
        if ($children.Count -eq 0) {
            $relative = $dir.FullName.Substring($rootLength).Replace("\", "/")
            $entryName = if ($Prefix) { "$Prefix/$relative/" } else { "$relative/" }
            $Zip.CreateEntry($entryName) | Out-Null
        }
    }
}

function Read-VersionField([string]$Path, [string]$Key) {
    if (-not (Test-Path -LiteralPath $Path)) { return "" }
    foreach ($line in Get-Content -LiteralPath $Path) {
        $separator = $line.IndexOf("=")
        if ($separator -gt 0) {
            $name = $line.Substring(0, $separator).Trim()
            if ($name -eq $Key) {
                return $line.Substring($separator + 1).Trim()
            }
        }
    }
    return ""
}

# ---------------------------------------------------------------------------
# 0. Checks
# ---------------------------------------------------------------------------
if (-not (Test-Path -LiteralPath $PackerSrc)) { throw "tools/Packer.cs introuvable." }
if (-not (Test-Path -LiteralPath $Icon))      { throw "assets/robotbotweb.ico introuvable. Lance tools/make-logo.ps1." }

$FirefoxDir = Join-Path $SourceDir "firefox"
$UserJs     = Join-Path (Join-Path $SourceDir "profile") "user.js"
$VersionTxt = Join-Path $SourceDir "VERSION"

if (-not (Test-Path -LiteralPath (Join-Path $FirefoxDir "firefox.exe"))) {
    throw "Build introuvable : lance d'abord build.ps1 (firefox.exe manquant dans $FirefoxDir)."
}
if (-not (Test-Path -LiteralPath $UserJs)) {
    throw "Template de profil introuvable : $UserJs"
}

if (-not (Test-Path -LiteralPath $CacheDir)) { New-Item -ItemType Directory -Path $CacheDir -Force | Out-Null }
if (-not (Test-Path -LiteralPath $DistDir))  { New-Item -ItemType Directory -Path $DistDir -Force | Out-Null }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

Write-Host "robotbotweb packaging" -ForegroundColor Magenta
Write-Host "  source : $SourceDir"
Write-Host "  sortie : $DistDir\$Name"

# ---------------------------------------------------------------------------
# 1. Payload ZIP (engine + profile template only)
# ---------------------------------------------------------------------------
$payload = Join-Path $CacheDir "payload.zip"
$metaPath = Join-Path $CacheDir "payload.meta"
if (Test-Path -LiteralPath $payload)  { Remove-Item -LiteralPath $payload -Force }
if (Test-Path -LiteralPath $metaPath) { Remove-Item -LiteralPath $metaPath -Force }

Write-Step "Compression du moteur Firefox et du template de profil"
$sw = [Diagnostics.Stopwatch]::StartNew()

$zipStream = [IO.File]::Open($payload, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
try {
    $zip = New-Object IO.Compression.ZipArchive($zipStream, [IO.Compression.ZipArchiveMode]::Create)
    try {
        Add-Tree $zip $FirefoxDir "firefox"

        Add-ZipFileSafe $zip $UserJs "profile/user.js"

        if (Test-Path -LiteralPath $VersionTxt) {
            Add-ZipFileSafe $zip $VersionTxt "VERSION"
        }
        $license = Join-Path $RepoRoot "LICENSE"
        if (Test-Path -LiteralPath $license) {
            Add-ZipFileSafe $zip $license "LICENSE"
        }
        $readme = Join-Path $RepoRoot "README.md"
        if (Test-Path -LiteralPath $readme) {
            Add-ZipFileSafe $zip $readme "README.md"
        }
    }
    finally {
        $zip.Dispose()
    }
}
finally {
    $zipStream.Dispose()
}
$sw.Stop()

$payloadSize = (Get-Item -LiteralPath $payload).Length
$payloadHash = Get-Sha256 $payload
Write-Ok ("ZIP cree : {0:N1} MB en {1:N1} s" -f ($payloadSize / 1MB), $sw.Elapsed.TotalSeconds)
Write-Ok "SHA-256 payload : $payloadHash"

# ---------------------------------------------------------------------------
# 2. Metadata embedded next to the payload
# ---------------------------------------------------------------------------
$version      = Read-VersionField $VersionTxt "firefox_version"
$locale       = Read-VersionField $VersionTxt "locale"
$built        = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
$metaLines = @(
    "robotbotweb",
    "version=$version",
    "locale=$locale",
    "payload_sha256=$payloadHash",
    "payload_bytes=$payloadSize",
    "built_utc=$built"
)
[IO.File]::WriteAllLines($metaPath, $metaLines, (New-Object System.Text.UTF8Encoding($false)))
Write-Ok "Metadonnees ecrites"

# ---------------------------------------------------------------------------
# 3. Compile the single-file launcher with the payload embedded
# ---------------------------------------------------------------------------
$csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path -LiteralPath $csc)) {
    $csc = Join-Path $env:WINDIR "Microsoft.NET\Framework\v4.0.30319\csc.exe"
}
if (-not (Test-Path -LiteralPath $csc)) {
    throw "csc.exe (.NET Framework 4.x) introuvable : impossible de compiler le livrable."
}

$exe = Join-Path $DistDir $Name
if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force }

Write-Step "Compilation du livrable unique"
& $csc /nologo /target:winexe /optimize+ /platform:anycpu `
    "/win32icon:$Icon" "/out:$exe" `
    /reference:System.dll `
    /reference:System.Windows.Forms.dll `
    /reference:System.Drawing.dll `
    /reference:System.IO.Compression.dll `
    /reference:System.IO.Compression.FileSystem.dll `
    "/resource:`"$payload`",robotbotweb.payload" `
    "/resource:`"$metaPath`",robotbotweb.meta" `
    $PackerSrc
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $exe)) {
    throw "Compilation du livrable echouee (csc code $LASTEXITCODE)."
}

$exeSize = (Get-Item -LiteralPath $exe).Length
$exeHash = Get-Sha256 $exe
Write-Ok ("Livrable cree : {0:N1} MB" -f ($exeSize / 1MB))
Write-Ok "SHA-256 exe : $exeHash"

# ---------------------------------------------------------------------------
# 4. Checksums file for publishing
# ---------------------------------------------------------------------------
$sums = Join-Path $DistDir "$Name.sha256"
"$exeHash  $Name" | Set-Content -LiteralPath $sums -Encoding ASCII
Write-Ok "Somme de controle : $sums"

Write-Step "Termine"
Write-Host "Distribue : $exe" -ForegroundColor Green
Write-Host "Premier lancement : extraction dans %LOCALAPPDATA%\robotbotweb\app" -ForegroundColor DarkGray
Write-Host "Profil persistant : %LOCALAPPDATA%\robotbotweb\profile" -ForegroundColor DarkGray
