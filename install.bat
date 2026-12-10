@echo off
setlocal
cd /d "%~dp0"

set PS_EXE=powershell.exe
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" (
    set PS_EXE=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File ".\enable-location.ps1"
exit /b %ERRORLEVEL%	