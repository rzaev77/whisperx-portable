@echo off
setlocal EnableExtensions
cd /d "%~dp0"

call "%~dp0tools\env.bat"

if not exist "%PYTHON_EXE%" (
    echo [WhisperX] Setup has not been run yet.
    echo Please run setup.bat once before launching the GUI.
    pause
    exit /b 1
)

start "" "%PYTHON_EXE%" -X utf8 "%~dp0gui\app.py" %*
exit /b 0
