#Requires -Version 5.1
<#
.SYNOPSIS
    Genere le logo robotbotweb (PNG + ICO + SVG) dans assets/.
    Logo 100% dessine localement, aucune dependance externe.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$RepoRoot = Split-Path -Parent $PSScriptRoot
$AssetsDir = Join-Path $RepoRoot "assets"
if (-not (Test-Path $AssetsDir)) { New-Item -ItemType Directory -Path $AssetsDir -Force | Out-Null }

function New-RoundedPath([single]$X, [single]$Y, [single]$W, [single]$H, [single]$R) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $R * 2
    $path.AddArc($X, $Y, $d, $d, 180, 90)
    $path.AddArc($X + $W - $d, $Y, $d, $d, 270, 90)
    $path.AddArc($X + $W - $d, $Y + $H - $d, $d, $d, 0, 90)
    $path.AddArc($X, $Y + $H - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function New-ShieldPath([single]$U) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.StartFigure()
    $path.AddLine((New-Object System.Drawing.PointF((512 * $U), (212 * $U))), (New-Object System.Drawing.PointF((748 * $U), (310 * $U))))
    $path.AddLine((New-Object System.Drawing.PointF((748 * $U), (310 * $U))), (New-Object System.Drawing.PointF((748 * $U), (536 * $U))))
    $path.AddBezier((New-Object System.Drawing.PointF((748 * $U), (536 * $U))), (New-Object System.Drawing.PointF((748 * $U), (664 * $U))), (New-Object System.Drawing.PointF((664 * $U), (774 * $U))), (New-Object System.Drawing.PointF((512 * $U), (846 * $U))))
    $path.AddBezier((New-Object System.Drawing.PointF((512 * $U), (846 * $U))), (New-Object System.Drawing.PointF((360 * $U), (774 * $U))), (New-Object System.Drawing.PointF((276 * $U), (664 * $U))), (New-Object System.Drawing.PointF((276 * $U), (536 * $U))))
    $path.AddLine((New-Object System.Drawing.PointF((276 * $U), (536 * $U))), (New-Object System.Drawing.PointF((276 * $U), (310 * $U))))
    $path.CloseFigure()
    return $path
}

function New-LogoBitmap([int]$Size) {
    $bmp = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    $u = $Size / 1024.0

    # Deep slate app tile with a restrained vertical gradient.
    $bgPath = New-RoundedPath 0 0 $Size $Size (210 * $u)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(0, 0)),
        (New-Object System.Drawing.PointF(0, $Size)),
        [System.Drawing.Color]::FromArgb(255, 19, 25, 39),
        [System.Drawing.Color]::FromArgb(255, 6, 9, 15))
    $g.FillPath($bgBrush, $bgPath)

    if ($Size -ge 64) {
        $edgePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(30, 255, 255, 255), (7 * $u))
        $g.DrawPath($edgePen, $bgPath)
        $edgePen.Dispose()
    }

    # Soft indigo halo behind the shield.
    if ($Size -ge 48) {
        $glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
        $glowPath.AddEllipse((112 * $u), (92 * $u), (800 * $u), (800 * $u))
        $glow = New-Object System.Drawing.Drawing2D.PathGradientBrush($glowPath)
        $glow.CenterColor = [System.Drawing.Color]::FromArgb(46, 120, 160, 255)
        $glow.SurroundColors = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 120, 160, 255))
        $g.FillPath($glow, $glowPath)
        $glow.Dispose()
        $glowPath.Dispose()
    }

    # Shield.
    $shield = New-ShieldPath $u
    $shieldBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        ([System.Drawing.PointF]::new([single](512 * $u), [single](212 * $u))),
        ([System.Drawing.PointF]::new([single](512 * $u), [single](846 * $u))),
        [System.Drawing.Color]::FromArgb(255, 192, 212, 255),
        [System.Drawing.Color]::FromArgb(255, 104, 143, 240))
    $g.FillPath($shieldBrush, $shield)

    if ($Size -ge 64) {
        $rimPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(70, 255, 255, 255), (9 * $u))
        $g.DrawPath($rimPen, $shield)
        $rimPen.Dispose()
    }

    # Check cut out of the shield, tuned to stay legible at 16px.
    $checkPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 9, 13, 21), (80 * $u))
    $checkPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $checkPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $checkPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $points = [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF((406 * $u), (520 * $u))),
        (New-Object System.Drawing.PointF((489 * $u), (606 * $u))),
        (New-Object System.Drawing.PointF((632 * $u), (428 * $u)))
    )
    $g.DrawLines($checkPen, $points)
    $checkPen.Dispose()

    $shieldBrush.Dispose()
    $shield.Dispose()
    $bgBrush.Dispose()
    $bgPath.Dispose()
    $g.Dispose()
    return $bmp
}

function Save-Png([int]$Size, [string]$Path) {
    $bmp = New-LogoBitmap $Size
    $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

function Get-IcoDib([System.Drawing.Bitmap]$Bmp) {
    $s = $Bmp.Width
    $rect = New-Object System.Drawing.Rectangle(0, 0, $s, $s)
    $data = $Bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $raw = New-Object byte[] ($stride * $s)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $raw, 0, $raw.Length)
    $Bmp.UnlockBits($data)

    $xor = New-Object byte[] ($s * $s * 4)
    for ($y = 0; $y -lt $s; $y++) {
        $src = ($s - 1 - $y) * $stride
        [Array]::Copy($raw, $src, $xor, $y * $s * 4, $s * 4)
    }
    $maskRow = [int]([Math]::Floor(($s + 31) / 32) * 4)
    $and = New-Object byte[] ($maskRow * $s)

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([UInt32]40)
    $bw.Write([Int32]$s)
    $bw.Write([Int32]($s * 2))
    $bw.Write([UInt16]1)
    $bw.Write([UInt16]32)
    $bw.Write([UInt32]0)
    $bw.Write([UInt32]($s * $s * 4))
    $bw.Write([Int32]0)
    $bw.Write([Int32]0)
    $bw.Write([UInt32]0)
    $bw.Write([UInt32]0)
    $bw.Write($xor)
    $bw.Write($and)
    $bw.Flush()
    $bytes = $ms.ToArray()
    $bw.Dispose()
    $ms.Dispose()
    return $bytes
}

function Write-Ico([string]$Path, [int[]]$Sizes) {
    $images = @()
    foreach ($s in $Sizes) {
        $bmp = New-LogoBitmap $s
        $dib = Get-IcoDib $bmp
        $bmp.Dispose()
        $images += ,@($s, $dib)
    }

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([UInt16]0)
    $bw.Write([UInt16]1)
    $bw.Write([UInt16]$images.Count)

    $offset = 6 + (16 * $images.Count)
    foreach ($img in $images) {
        $s = $img[0]
        $dib = $img[1]
        if ($s -ge 256) { $bw.Write([byte]0) } else { $bw.Write([byte]$s) }
        if ($s -ge 256) { $bw.Write([byte]0) } else { $bw.Write([byte]$s) }
        $bw.Write([byte]0)
        $bw.Write([byte]0)
        $bw.Write([UInt16]1)
        $bw.Write([UInt16]32)
        $bw.Write([UInt32]$dib.Length)
        $bw.Write([UInt32]$offset)
        $offset += $dib.Length
    }
    foreach ($img in $images) { $bw.Write([byte[]]$img[1]) }
    $bw.Flush()
    [IO.File]::WriteAllBytes($Path, $ms.ToArray())
    $bw.Dispose()
    $ms.Dispose()
}

# Standard branding sizes.
$sizes = @(16, 24, 32, 48, 64, 128, 192, 256, 384)
foreach ($s in $sizes) {
    Save-Png $s (Join-Path $AssetsDir ("icon{0}.png" -f $s))
}
Save-Png 1024 (Join-Path $AssetsDir "robotbotweb-logo.png")

Write-Ico (Join-Path $AssetsDir "robotbotweb.ico") @(16, 24, 32, 48, 64, 128, 256)

# about.png banner (300x236) with wordmark.
$banner = New-Object System.Drawing.Bitmap(300, 236, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$bg = [System.Drawing.Graphics]::FromImage($banner)
$bg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$bg.Clear([System.Drawing.Color]::Transparent)
$logo = New-LogoBitmap 132
$bg.DrawImage($logo, 84, 8, 132, 132)
$logo.Dispose()
$fontName = "Segoe UI"
$font = New-Object System.Drawing.Font($fontName, 24, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fontSmall = New-Object System.Drawing.Font($fontName, 11, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$textBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 238, 241, 247))
$mutedBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 130, 139, 157))
$fmt = New-Object System.Drawing.StringFormat
$fmt.Alignment = [System.Drawing.StringAlignment]::Center
$bg.DrawString("robotbotweb", $font, $textBrush, (New-Object System.Drawing.RectangleF(0, 148, 300, 40)), $fmt)
$bg.DrawString("private browser - zero telemetry", $fontSmall, $mutedBrush, (New-Object System.Drawing.RectangleF(0, 188, 300, 24)), $fmt)
$bg.Dispose()
$banner.Save((Join-Path $AssetsDir "about.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$banner.Dispose()

# SVG versions.
$svgLogo = @'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    <linearGradient id="tile" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#131927"/>
      <stop offset="1" stop-color="#06090f"/>
    </linearGradient>
    <linearGradient id="shield" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#c0d4ff"/>
      <stop offset="1" stop-color="#688ff0"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" rx="210" fill="url(#tile)"/>
  <path d="M512 212l236 98v226c0 128-84 238-236 310-152-72-236-182-236-310V310l236-98z" fill="url(#shield)"/>
  <path d="M406 520l83 86 143-178" fill="none" stroke="#090d15" stroke-width="80" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
'@
[IO.File]::WriteAllText((Join-Path $AssetsDir "about-logo.svg"), $svgLogo, (New-Object System.Text.UTF8Encoding($false)))

function New-Wordmark([string]$Text) {
    return @"
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 520 120" width="520" height="120">
  <rect x="4" y="22" width="76" height="76" rx="20" fill="#101622"/>
  <path d="M42 36l20 8.5v19c0 10.7-7.1 20-20 26.1-12.9-6.1-20-15.4-20-26.1v-19L42 36z" fill="#8fb2ff"/>
  <path d="M32 61l7 7.3 12.4-15.2" fill="none" stroke="#0b0f17" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>
  <text x="102" y="79" font-family="Segoe UI, Arial, sans-serif" font-size="54" font-weight="700" fill="#eef1f7">$Text</text>
</svg>
"@
}

[IO.File]::WriteAllText((Join-Path $AssetsDir "about-wordmark.svg"), (New-Wordmark "robotbotweb"), (New-Object System.Text.UTF8Encoding($false)))
[IO.File]::WriteAllText((Join-Path $AssetsDir "firefox-wordmark.svg"), (New-Wordmark "robotbotweb"), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "Assets generes dans $AssetsDir" -ForegroundColor Green
Get-ChildItem $AssetsDir | Select-Object Name, Length
