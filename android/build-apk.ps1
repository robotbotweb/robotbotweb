$ErrorActionPreference = "Stop"

$tools = Join-Path $env:LOCALAPPDATA "rbw-android-tools"
$jdk = Join-Path $tools "jdk17"
$sdk = Join-Path $tools "sdk"
$gradle = Join-Path $tools "gradle811\bin\gradle.bat"
$apksigner = Join-Path $sdk "build-tools\36.0.0\apksigner.bat"
$keytool = Join-Path $jdk "bin\keytool.exe"
$keystore = Join-Path $tools "robotbotweb-release.jks"
$storepass = "robotbotweb2026"

if (-not (Test-Path -LiteralPath $gradle)) { throw "Gradle introuvable. Lance d'abord le script d'installation des outils." }

$env:JAVA_HOME = $jdk
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$env:PATH = "$jdk\bin;$sdk\platform-tools;$env:PATH"

$project = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Split-Path -Parent $project
Push-Location -LiteralPath $project
try {
    & $gradle --no-daemon assembleRelease
    if ($LASTEXITCODE -ne 0) { throw "La compilation a echoue (code $LASTEXITCODE)." }
} finally {
    Pop-Location
}

$unsigned = Join-Path $project "app\build\outputs\apk\release\app-release-unsigned.apk"
if (-not (Test-Path -LiteralPath $unsigned)) { throw "APK non signe introuvable: $unsigned" }

if (-not (Test-Path -LiteralPath $keystore)) {
    Write-Output "creation du keystore (autosigne)"
    & $keytool -genkeypair -v -keystore $keystore -alias robotbotweb `
        -keyalg RSA -keysize 2048 -validity 10000 `
        -storepass $storepass -keypass $storepass `
        -dname "CN=robotbotweb, OU=Independent, O=robotbotweb, L=Paris, ST=France, C=FR"
    if ($LASTEXITCODE -ne 0) { throw "Creation du keystore impossible." }
}

$dist = Join-Path $repo "dist"
New-Item -ItemType Directory -Path $dist -Force | Out-Null
$out = Join-Path $dist "robotbotweb-mobile.apk"

Write-Output "signature de l'APK (v1 + v2 + v3)"
& $apksigner sign --ks $keystore --ks-key-alias robotbotweb `
    --ks-pass pass:$storepass --key-pass pass:$storepass `
    --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true `
    --out $out $unsigned
if ($LASTEXITCODE -ne 0) { throw "Signature impossible." }

& $apksigner verify --verbose $out
if ($LASTEXITCODE -ne 0) { throw "Verification de la signature impossible." }

$hash = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash.ToLowerInvariant()
[IO.File]::WriteAllText("$out.sha256", "$hash  robotbotweb-mobile.apk`n")
Write-Output "APK_READY $out bytes=$((Get-Item $out).Length) sha256=$hash"
