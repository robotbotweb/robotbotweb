#Requires -Version 5.1
<#
.SYNOPSIS
    Lance robotbotweb en mode developpement (build local).
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\launch.ps1 https://example.org
#>
[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Arguments
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = $PSScriptRoot
$Launcher = Join-Path $RepoRoot "robotbotweb.exe"
$Firefox  = Join-Path $RepoRoot "build\robotbotweb\firefox\firefox.exe"

if (-not (Test-Path $Launcher) -or -not (Test-Path $Firefox)) {
    Write-Host "robotbotweb n'est pas encore construit. Build en cours..." -ForegroundColor Yellow
    & (Join-Path $RepoRoot "build.ps1")
}

if (-not (Test-Path $Launcher)) {
    throw "robotbotweb.exe introuvable apres le build."
}

if ($Arguments -and $Arguments.Count -gt 0) {
    Start-Process -FilePath $Launcher -ArgumentList $Arguments -WorkingDirectory $RepoRoot
}
else {
    Start-Process -FilePath $Launcher -WorkingDirectory $RepoRoot
}
