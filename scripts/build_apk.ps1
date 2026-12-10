# Builds a release APK using keys from .env (Windows PowerShell).
# Usage:  .\scripts\build_apk.ps1            (build only)
#         .\scripts\build_apk.ps1 -Install   (build and install over USB)
param([switch]$Install)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
if (-not (Test-Path ".env")) { throw "Create .env from .env.example first." }
flutter build apk --release --dart-define-from-file=.env
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$apk = "build\app\outputs\flutter-apk\app-release.apk"
Write-Host "APK: $apk"
if ($Install) { adb install -r $apk }
