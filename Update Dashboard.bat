@echo off
REM Double-click this file to refresh the dashboard data (from any new
REM .xlsx dropped in this folder) and push the update to GitHub.
REM Just calls scripts\refresh-and-deploy.ps1 - see that file for details.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\refresh-and-deploy.ps1"

echo.
echo ------------------------------------------------------------
echo Done. Press any key to close this window.
pause >nul
