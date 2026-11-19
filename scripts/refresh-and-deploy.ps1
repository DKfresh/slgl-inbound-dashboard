# Full refresh pipeline, run from the user's own Windows machine:
#   1. Rebuild data/slgl-data.json from any new Excel file dropped in this
#      folder (scripts/refresh-from-inbox.py).
#   2. Commit + push to GitHub (scripts/deploy.ps1), which triggers a
#      GitHub Actions redeploy of the Pages site.
#
# Needs Python 3 installed and on PATH (python or py launcher).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\refresh-and-deploy.ps1

$ErrorActionPreference = "Continue"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

$PythonCmd = $null
foreach ($candidate in @("python", "py")) {
    if (Get-Command $candidate -ErrorAction SilentlyContinue) { $PythonCmd = $candidate; break }
}
if (-not $PythonCmd) {
    Write-Error "Python not found on PATH. Install Python 3 (python.org) or run scripts\build-dashboard-data.py manually, then scripts\deploy.ps1."
    exit 1
}

Write-Host "Running $PythonCmd scripts\refresh-from-inbox.py ..."
& $PythonCmd scripts\refresh-from-inbox.py
if ($LASTEXITCODE -ne 0) {
    Write-Error "refresh-from-inbox.py failed (exit $LASTEXITCODE) - stopping before touching git."
    exit $LASTEXITCODE
}

& (Join-Path $PSScriptRoot "deploy.ps1")
