@echo off
chcp 65001 >nul 2>&1
setlocal EnableExtensions
cd /d "%~dp0"

call "%~dp0tools\env.bat"

if not exist "%PYTHON_EXE%" (
    echo [WhisperX] Установка ещё не выполнена.
    echo Сначала запустите setup.bat, затем повторите.
    pause
    exit /b 1
)

start "" "%PYTHON_EXE%" -X utf8 "%~dp0gui\app.py" %*
exit /b 0
