<#
.SYNOPSIS
    Capture la page d'accueil robotbotweb pour la page de telechargement.

.DESCRIPTION
    Lance le Firefox du build en mode headless avec Marionette, ouvre about:newtab,
    fige les animations, puis ecrit :
      docs/assets/start.png  (capture 1366x683)
      docs/assets/og.png     (banniere 1200x630 pour les reseaux sociaux)

    Necessite build/robotbotweb/firefox/firefox.exe (lance build.ps1 avant).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\tools\capture-start.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$ff = Join-Path $repoRoot "build\robotbotweb\firefox\firefox.exe"
$assetsDir = Join-Path $repoRoot "docs\assets"

if (-not (Test-Path -LiteralPath $ff)) {
    throw "firefox.exe introuvable : $ff. Lance build.ps1 avant."
}

New-Item -ItemType Directory -Path $assetsDir -Force | Out-Null

$tempRoot = [IO.Path]::Combine([Environment]::GetFolderPath("LocalApplicationData"), "Temp")
$profileDir = [IO.Path]::Combine($tempRoot, "rbw-shot-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $profileDir -Force | Out-Null

$env:MOZ_CRASHREPORTER_DISABLE = "1"
$proc = Start-Process -FilePath $ff -ArgumentList @(
    "-marionette", "-remote-allow-system-access", "-headless", "-no-remote",
    "-profile", $profileDir, "about:newtab"
) -PassThru

Write-Host "Firefox headless : pid $($proc.Id)" -ForegroundColor DarkGray

$client = $null
for ($i = 0; $i -lt 240; $i++) {
    Start-Sleep -Milliseconds 500
    try {
        $client = New-Object Net.Sockets.TcpClient
        $client.Connect("127.0.0.1", 2828)
        if ($client.Connected) { break }
    }
    catch {
        if ($client) { $client.Dispose(); $client = $null }
    }
}
if (-not $client -or -not $client.Connected) { throw "Marionette ne repond pas sur 127.0.0.1:2828." }
$stream = $client.GetStream()

function Read-Packet {
    $lenStr = ""
    while ($true) {
        $b = $stream.ReadByte()
        if ($b -lt 0) { throw "Connexion Marionette fermee." }
        if ($b -eq 58) { break }
        $lenStr += [char]$b
    }
    $len = [int]$lenStr
    $buf = New-Object byte[] $len
    $read = 0
    while ($read -lt $len) {
        $r = $stream.Read($buf, $read, $len - $read)
        if ($r -le 0) { throw "Connexion Marionette fermee." }
        $read += $r
    }
    return (ConvertFrom-Json ([Text.Encoding]::UTF8.GetString($buf)))
}

function Send-Command([int]$Id, [string]$Name, $Params) {
    $json = ConvertTo-Json -InputObject @(0, $Id, $Name, $Params) -Depth 20 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $prefix = [Text.Encoding]::ASCII.GetBytes("$($bytes.Length):")
    $stream.Write($prefix, 0, $prefix.Length)
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Flush()
    while ($true) {
        $packet = Read-Packet
        if ($packet -is [array] -and $packet.Count -ge 4 -and $packet[1] -eq $Id) { return $packet }
    }
}

function Get-Value($Response) {
    if ($Response[2]) { return "ERROR: $($Response[2].error): $($Response[2].message)" }
    $value = $Response[3]
    if ($null -ne $value -and $value.PSObject.Properties.Match("value").Count -gt 0) { return $value.value }
    return $value
}

try {
    Read-Packet | Out-Null
    Send-Command 1 "WebDriver:NewSession" @{ capabilities = @{} } | Out-Null
    Send-Command 2 "Marionette:SetContext" @{ value = "content" } | Out-Null

    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 1
        $result = Get-Value (Send-Command (10 + $i) "WebDriver:ExecuteScript" @{
            script = "return document.readyState === 'complete' && !!document.querySelector('.tile');"
            args = @()
        })
        if ($result -eq $true) { $ready = $true; break }
    }
    if (-not $ready) { throw "La page d'accueil ne s'est pas chargee." }

    $info = Get-Value (Send-Command 50 "WebDriver:ExecuteScript" @{
        script = "document.getAnimations().forEach(function(a){ try { a.finish(); } catch(e){} }); if (document.activeElement && document.activeElement.blur) document.activeElement.blur(); return document.title + '|' + innerWidth + 'x' + innerHeight + '|' + document.querySelectorAll('.tile').length;"
        args = @()
    })
    Write-Host "Page : $info" -ForegroundColor DarkGray

    $shot = Get-Value (Send-Command 60 "WebDriver:TakeScreenshot" @{ full = $false; hash = $false })
    if ($shot -is [string] -and $shot.StartsWith("ERROR:")) {
        Send-Command 61 "Marionette:SetContext" @{ value = "chrome" } | Out-Null
        $shot = Get-Value (Send-Command 62 "WebDriver:TakeScreenshot" @{ full = $false; hash = $false })
    }
    if (-not ($shot -is [string]) -or $shot.Length -lt 10000) { throw "Capture invalide : $shot" }

    $startPath = Join-Path $assetsDir "start.png"
    [IO.File]::WriteAllBytes($startPath, [Convert]::FromBase64String($shot))

    Add-Type -AssemblyName System.Drawing
    $src = [System.Drawing.Bitmap]::FromFile($startPath)
    try {
        $canvas = New-Object System.Drawing.Bitmap(1200, 630, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($canvas)
        try {
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.Clear([System.Drawing.Color]::FromArgb(255, 6, 7, 11))
            $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 15, 1200, 600)))
        }
        finally { $g.Dispose() }
        $ogPath = Join-Path $assetsDir "og.png"
        $canvas.Save($ogPath, [System.Drawing.Imaging.ImageFormat]::Png)
        $canvas.Dispose()
    }
    finally { $src.Dispose() }

    $s = Get-Item -LiteralPath $startPath
    $o = Get-Item -LiteralPath $ogPath
    Write-Host ""
    Write-Host "Captures ecrites" -ForegroundColor Cyan
    Write-Host ("  {0}  1366x683  {1:N0} octets" -f $s.FullName, $s.Length) -ForegroundColor DarkGray
    Write-Host ("  {0}  1200x630  {1:N0} octets" -f $o.FullName, $o.Length) -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "Publie ensuite docs/ sur GitHub Pages (voir PUBLISH.md)." -ForegroundColor Yellow
}
finally {
    try { Send-Command 99 "WebDriver:DeleteSession" @{} | Out-Null } catch {}
    try { $client.Dispose() } catch {}
    try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
    Start-Sleep -Seconds 1
    Get-CimInstance Win32_Process -Filter "Name='firefox.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -like "*$profileDir*" } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Milliseconds 500
    Remove-Item -LiteralPath $profileDir -Recurse -Force -ErrorAction SilentlyContinue
}
