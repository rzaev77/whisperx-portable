@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

call "%~dp0tools\env.bat"

if not exist "%PYTHON_EXE%" (
    echo [WhisperX-CLI] Setup has not been run yet.
    echo Please run setup.bat once before using the CLI launcher.
    pause
    exit /b 1
)

if "%~1"=="" (
    echo Drag-and-drop one or more audio/video files onto this script,
    echo or pass them as arguments:
    echo.
    echo   WhisperX-CLI.bat path\to\audio.mp3
    echo.
    echo Forwarding to the underlying whisperx CLI:
    "%PYTHON_EXE%" -m whisperx --help
    pause
    exit /b 0
)

REM Default to a portable output directory if the user did not specify one.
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
echo Output saved under: %WHISPERX_HOME%\output
pause
exit /b %RC%
