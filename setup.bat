@echo off
setlocal EnableExtensions
cd /d "%~dp0"

REM ============================================================
REM  WhisperX Portable - one-time installer
REM
REM  Downloads a portable Python build, ffmpeg and installs
REM  WhisperX with all dependencies into ./runtime/.
REM  After this completes you can copy the whole folder to any
REM  Windows machine with an NVIDIA driver and run WhisperX.bat.
REM ============================================================

where powershell.exe >nul 2>&1
if errorlevel 1 (
    echo [ERROR] PowerShell is required but was not found.
    echo PowerShell ships with every supported version of Windows.
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\setup.ps1" %*
set "RC=%ERRORLEVEL%"

echo.
if %RC% NEQ 0 (
    echo [setup.bat] Setup failed with code %RC%.
) else (
    echo [setup.bat] Setup finished successfully.
    echo You can now run WhisperX.bat to launch the GUI.
)
echo.
pause
exit /b %RC%
