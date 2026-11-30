@echo off
chcp 65001 >nul
setlocal
set "DIR=%~dp0"
if not exist "%DIR%play_menu.ps1" (
  echo [ERROR] play_menu.ps1 not found next to this .bat
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%DIR%play_menu.ps1" %*
if errorlevel 1 echo [ERROR] the script exited with an error.
echo.
echo Press any key to close this window ...
pause >nul
