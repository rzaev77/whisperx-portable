@echo off
chcp 65001 >nul 2>&1
setlocal EnableExtensions
cd /d "%~dp0"

REM ============================================================
REM  WhisperX Portable - однократная установка
REM
REM  Скачивает портативный Python, ffmpeg и устанавливает WhisperX
REM  со всеми зависимостями в ./runtime/.
REM  После завершения папку можно скопировать на любую Windows-машину
REM  с драйвером NVIDIA и запустить WhisperX.bat.
REM ============================================================

where powershell.exe >nul 2>&1
if errorlevel 1 (
    echo [ОШИБКА] PowerShell не найден, но он необходим.
    echo PowerShell входит во все поддерживаемые версии Windows.
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\setup.ps1" %*
set "RC=%ERRORLEVEL%"

echo.
if %RC% NEQ 0 (
    echo [setup.bat] Установка завершилась с ошибкой, код %RC%.
) else (
    echo [setup.bat] Установка успешно завершена.
    echo Теперь можно запустить WhisperX.bat для открытия GUI.
)
echo.
pause
exit /b %RC%
