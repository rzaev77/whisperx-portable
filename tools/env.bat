@echo off
REM ============================================================
REM  Common environment for WhisperX Portable launchers.
REM  Sourced via `call "%~dp0tools\env.bat"` from the parent .bat.
REM ============================================================

REM Resolve the repo root (= parent of this script's directory).
for %%I in ("%~dp0..") do set "WHISPERX_HOME=%%~fI"

set "PYTHON_DIR=%WHISPERX_HOME%\runtime\python"
set "VENV_DIR=%WHISPERX_HOME%\runtime\venv"
set "PYTHON_EXE=%VENV_DIR%\Scripts\python.exe"
set "FFMPEG_BIN=%WHISPERX_HOME%\runtime\ffmpeg\bin"
set "TORCH_LIB=%VENV_DIR%\Lib\site-packages\torch\lib"

REM Make ffmpeg, the venv scripts and PyTorch's bundled CUDA DLLs visible.
set "PATH=%FFMPEG_BIN%;%TORCH_LIB%;%VENV_DIR%\Scripts;%PATH%"

REM Force UTF-8 for filenames / stdout. Whisper outputs JSON/SRT in many
REM languages, this prevents mojibake on legacy code-page consoles.
set "PYTHONUTF8=1"
set "PYTHONIOENCODING=utf-8"

REM Pin Hugging Face / model caches inside the portable folder so
REM nothing leaks into %USERPROFILE%.
set "WHISPERX_CACHE=%WHISPERX_HOME%\models"
set "HF_HOME=%WHISPERX_CACHE%\huggingface"
set "TRANSFORMERS_CACHE=%HF_HOME%\transformers"
set "TORCH_HOME=%WHISPERX_CACHE%\torch"
set "XDG_CACHE_HOME=%WHISPERX_CACHE%"

if not exist "%WHISPERX_CACHE%" mkdir "%WHISPERX_CACHE%" >nul 2>&1
if not exist "%HF_HOME%" mkdir "%HF_HOME%" >nul 2>&1
