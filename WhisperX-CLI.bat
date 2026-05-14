@echo off
chcp 65001 >nul 2>&1
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

call "%~dp0tools\env.bat"

if not exist "%PYTHON_EXE%" (
    echo [WhisperX-CLI] Установка ещё не выполнена.
    echo Сначала запустите setup.bat, затем используйте этот лаунчер.
    pause
    exit /b 1
)

if "%~1"=="" (
    echo Перетащите один или несколько аудио/видео файлов на этот скрипт
    echo или передайте их аргументами:
    echo.
    echo   WhisperX-CLI.bat путь\к\audio.mp3
    echo.
    echo Передаю в CLI whisperx --help:
    "%PYTHON_EXE%" -m whisperx --help
    pause
    exit /b 0
)

REM Если пользователь не указал --output_dir, используем папку проекта.
set "HAS_OUTPUT_DIR="
for %%A in (%*) do (
    if /I "%%~A"=="--output_dir" set "HAS_OUTPUT_DIR=1"
    if /I "%%~A"=="-o"           set "HAS_OUTPUT_DIR=1"
)

set "EXTRA_ARGS="
if not defined HAS_OUTPUT_DIR (
    set "EXTRA_ARGS=--output_dir "%WHISPERX_HOME%\output""
)

"%PYTHON_EXE%" -m whisperx %* %EXTRA_ARGS%
set "RC=%ERRORLEVEL%"

echo.
echo Результаты сохранены в: %WHISPERX_HOME%\output
pause
exit /b %RC%
