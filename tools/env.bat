@echo off
REM ============================================================
REM  Общее окружение для лаунчеров WhisperX Portable.
REM  Подключается через `call "%~dp0tools\env.bat"` из родительского .bat.
REM ============================================================

REM Корень репозитория = родительская папка этого скрипта.
for %%I in ("%~dp0..") do set "WHISPERX_HOME=%%~fI"

set "PYTHON_DIR=%WHISPERX_HOME%\runtime\python"
set "VENV_DIR=%WHISPERX_HOME%\runtime\venv"
set "PYTHON_EXE=%VENV_DIR%\Scripts\python.exe"
set "FFMPEG_BIN=%WHISPERX_HOME%\runtime\ffmpeg\bin"
set "TORCH_LIB=%VENV_DIR%\Lib\site-packages\torch\lib"

REM Делаем видимыми ffmpeg, venv Scripts и cuDNN DLL из PyTorch.
set "PATH=%FFMPEG_BIN%;%TORCH_LIB%;%VENV_DIR%\Scripts;%PATH%"

REM Принудительный UTF-8 для имён файлов и stdout. WhisperX печатает
REM JSON/SRT на разных языках - это предотвращает мусор в консолях
REM с устаревшей кодовой страницей.
set "PYTHONUTF8=1"
set "PYTHONIOENCODING=utf-8"

REM Кеши Hugging Face / моделей фиксируем внутри портативной папки,
REM чтобы ничего не утекало в %USERPROFILE%.
set "WHISPERX_CACHE=%WHISPERX_HOME%\models"
set "HF_HOME=%WHISPERX_CACHE%\huggingface"
set "TRANSFORMERS_CACHE=%HF_HOME%\transformers"
set "TORCH_HOME=%WHISPERX_CACHE%\torch"
set "XDG_CACHE_HOME=%WHISPERX_CACHE%"

if not exist "%WHISPERX_CACHE%" mkdir "%WHISPERX_CACHE%" >nul 2>&1
if not exist "%HF_HOME%" mkdir "%HF_HOME%" >nul 2>&1
