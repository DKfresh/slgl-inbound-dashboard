# Deploys the SLGL Inbound Control Tower dashboard to GitHub Pages.
#
# Run this from the user's own Windows machine (PowerShell), NOT from inside
# Claude's sandbox - the sandbox's network blocks git push/GitHub API writes,
# but this machine's normal internet connection does not.
#
# What it does:
#   1. Makes sure this folder is a healthy git repo wired up to the GitHub
#      remote (self-heals on first run, or if the .git folder ever gets
#      corrupted).
#   2. Commits whatever changed in data/slgl-data.json, source files, etc.
#   3. Pushes to GitHub. GitHub Actions then redeploys the Pages site.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\deploy.ps1
#
# To refresh data from a new Excel file AND deploy in one step, run
# scripts\refresh-and-deploy.ps1 instead (it calls this script at the end).

# Not "Stop": this PowerShell treats a native command's stderr output (even
# on commands we expect might harmlessly fail, like "remote remove origin"
# when origin doesn't exist yet) as a terminating error under that setting.
# We check $LASTEXITCODE explicitly after every git command that matters.
$ErrorActionPreference = "Continue"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$RemoteUrl = "https://github.com/DKfresh/slgl-inbound-dashboard.git"
$TokenFile = Join-Path $RepoRoot ".github-token"

Set-Location $RepoRoot

if (-not (Test-Path $TokenFile)) {
    Write-Error "Missing $TokenFile - put your GitHub personal access token in this file (one line, no quotes) and try again."
    exit 1
}
$Token = (Get-Content $TokenFile -Raw).Trim()
$PushUrl = "https://DKfresh:$Token@github.com/DKfresh/slgl-inbound-dashboard.git"
$GitDir = Join-Path $RepoRoot ".git"

# Clear out any stale lock files left behind by an earlier interrupted git
# process (e.g. from Claude's sandbox, which can't delete these itself).
# Safe to always do this before anything else: a real concurrent git process
# would still be holding these, but nothing else should be running here.
if (Test-Path $GitDir) {
    Get-ChildItem -Path $GitDir -Recurse -Filter "*.lock" -ErrorAction SilentlyContinue |
        ForEach-Object { Remove-Item -Force $_.FullName -ErrorAction SilentlyContinue }
}

function Test-HealthyRepo {
    if (-not (Test-Path $GitDir)) { return $false }
    git rev-parse HEAD *> $null
    if ($LASTEXITCODE -ne 0) { return $false }
    git status *> $null
    return $LASTEXITCODE -eq 0
}

if (-not (Test-HealthyRepo)) {
    Write-Host "No healthy git repo here yet - setting one up (one-time)..."
    if (Test-Path $GitDir) {
        Remove-Item -Recurse -Force $GitDir
    }
    git init -q
    git config user.email "doug.kim@serenaandlily.com"
    git config user.name "Doug Kim"
}

# Always re-sync onto the remote's current tip before committing, regardless
# of whether the local repo looked "healthy" - old local history here (e.g.
# a leftover single commit from an earlier broken setup) can otherwise be
# unrelated to or behind the remote, which makes the push below a
# non-fast-forward rejection. `reset --mixed` only moves HEAD/the index; it
# does not touch the working-tree files already sitting in this folder, so
# nothing gets overwritten - the next `git add -A` just picks up the real
# difference between the current files and the remote's latest commit.
git remote remove origin 2>$null
git remote add origin $RemoteUrl
git fetch origin main -q
if ($LASTEXITCODE -ne 0) {
    Write-Error "git fetch failed (exit $LASTEXITCODE) - check your internet connection and try again."
    exit $LASTEXITCODE
}
git reset --mixed origin/main *> $null
git branch -M main 2>$null

git add -A
if ($LASTEXITCODE -ne 0) {
    Write-Error "git add failed (exit $LASTEXITCODE) - see output above."
    exit $LASTEXITCODE
}
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
    Write-Host "No changes to deploy - data is already up to date on GitHub."
    exit 0
}

$Message = "Refresh dashboard data ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))"
git commit -q -m $Message
if ($LASTEXITCODE -ne 0) {
    Write-Error "git commit failed (exit $LASTEXITCODE) - see output above."
    exit $LASTEXITCODE
}

git push $PushUrl HEAD:main
if ($LASTEXITCODE -ne 0) {
    Write-Error "git push failed (exit $LASTEXITCODE) - see output above. The commit was made locally but NOT pushed."
    exit $LASTEXITCODE
}

Write-Host "Pushed to GitHub. GitHub Actions will redeploy the Pages site shortly:"
Write-Host "https://dkfresh.github.io/slgl-inbound-dashboard/"
