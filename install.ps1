$ErrorActionPreference = "Stop"

$ProfileName = "5G-NR-LTE-Field"
$SourceDir = Join-Path $PSScriptRoot "profiles\$ProfileName"
$TargetDir = Join-Path $env:APPDATA "Wireshark\profiles\$ProfileName"

if (-not (Test-Path $SourceDir)) {
    throw "Profile source directory not found: $SourceDir"
}

New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
Copy-Item -Path (Join-Path $SourceDir "*") -Destination $TargetDir -Force

Write-Host "[OK] Installed Wireshark profile '$ProfileName' to: $TargetDir" -ForegroundColor Green
Write-Host "Open Wireshark 4.x and select Profile: '$ProfileName' in the bottom-right status bar (or launch: wireshark -C $ProfileName)."
