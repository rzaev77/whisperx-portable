<#
.SYNOPSIS
    One-time installer for WhisperX Portable on Windows.

.DESCRIPTION
    Downloads a portable Python distribution (python-build-standalone),
    ffmpeg, then installs WhisperX with the requested compute backend
    into a self-contained runtime directory next to this script.

    After the installer finishes the entire repo folder is portable:
    copy it to another Windows machine with an NVIDIA driver and run
    WhisperX.bat -- no system-wide installation required.

.PARAMETER Backend
    cuda  : install PyTorch with CUDA 12.8 wheels (default, requires NVIDIA driver R555+)
    cpu   : install CPU-only PyTorch wheels
    auto  : pick cuda if `nvidia-smi` is available, otherwise cpu

.PARAMETER PythonVersion
    Major.minor of the Python interpreter to download. Defaults to 3.12.
    WhisperX supports 3.10..3.13.

.PARAMETER Force
    Wipe an existing runtime/ directory before installing.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\setup.ps1
    powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Backend cpu
    powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Backend auto -Force
#>
[CmdletBinding()]
param(
    [ValidateSet('cuda', 'cpu', 'auto')]
    [string]$Backend = 'cuda',

    [ValidatePattern('^3\.(1[0-3])$')]
    [string]$PythonVersion = '3.12',

    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # speeds up Invoke-WebRequest hugely

# ---------------------------------------------------------------
# Paths
# ---------------------------------------------------------------
$RepoRoot   = Split-Path -Parent $PSScriptRoot
$RuntimeDir = Join-Path $RepoRoot 'runtime'
$DownloadDir = Join-Path $RepoRoot 'downloads'
$PythonDir  = Join-Path $RuntimeDir 'python'
$VenvDir    = Join-Path $RuntimeDir 'venv'
$FfmpegDir  = Join-Path $RuntimeDir 'ffmpeg'
$ModelsDir  = Join-Path $RepoRoot   'models'
$OutputDir  = Join-Path $RepoRoot   'output'

function Write-Step($msg) { Write-Host ""; Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Info($msg) { Write-Host "    $msg" -ForegroundColor DarkGray }
function Write-Ok  ($msg) { Write-Host "    $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "    $msg" -ForegroundColor Yellow }
function Fail($msg) { Write-Host "[ERROR] $msg" -ForegroundColor Red; exit 1 }

# ---------------------------------------------------------------
# Architecture & backend resolution
# ---------------------------------------------------------------
if ([Environment]::Is64BitOperatingSystem -eq $false) {
    Fail "WhisperX Portable requires 64-bit Windows."
}

if ($Backend -eq 'auto') {
    $nvsmi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
    if ($nvsmi) {
        Write-Info "nvidia-smi detected -> installing CUDA backend."
        $Backend = 'cuda'
    } else {
        Write-Info "No NVIDIA driver detected -> installing CPU backend."
        $Backend = 'cpu'
    }
}

Write-Step "WhisperX Portable installer"
Write-Info "Repo root      : $RepoRoot"
Write-Info "Backend        : $Backend"
Write-Info "Python version : $PythonVersion"
Write-Info "Runtime dir    : $RuntimeDir"

# ---------------------------------------------------------------
# Pre-flight: ffmpeg + tar checks
# ---------------------------------------------------------------
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if (-not $tar) {
    Fail "tar.exe was not found. Windows 10 1803+ ships with bsdtar; please update Windows or install GNU tar."
}

# ---------------------------------------------------------------
# Optional clean
# ---------------------------------------------------------------
if ($Force -and (Test-Path $RuntimeDir)) {
    Write-Step "Removing existing runtime directory (--Force)"
    Remove-Item -LiteralPath $RuntimeDir -Recurse -Force
}

New-Item -ItemType Directory -Force -Path $RuntimeDir, $DownloadDir, $ModelsDir, $OutputDir | Out-Null

# ---------------------------------------------------------------
# 1. Resolve latest python-build-standalone release
# ---------------------------------------------------------------
function Get-PbsAssetUrl {
    param([string]$PyMinor)

    $latestUrl = 'https://raw.githubusercontent.com/astral-sh/python-build-standalone/latest-release/latest-release.json'
    Write-Info "Fetching python-build-standalone metadata..."
    $latest = Invoke-RestMethod -UseBasicParsing -Uri $latestUrl

    # Pull the GitHub release JSON to enumerate assets.
    $releaseApi = "https://api.github.com/repos/astral-sh/python-build-standalone/releases/tags/$($latest.tag)"
    try {
        $release = Invoke-RestMethod -UseBasicParsing -Uri $releaseApi -Headers @{
            'User-Agent' = 'whisperx-portable-setup'
            'Accept'     = 'application/vnd.github+json'
        }
    } catch {
        Write-Warn "GitHub API unreachable, falling back to direct URL pattern."
        # Best-effort fallback. The exact patch version is not in the metadata file
        # so we cannot construct the URL without listing assets. Surface the error.
        Fail "Could not list python-build-standalone assets: $($_.Exception.Message)"
    }

    # Match: cpython-<full>+<tag>-x86_64-pc-windows-msvc-install_only.tar.gz
    # We want non-stripped install_only build.
    $pattern = "^cpython-$([regex]::Escape($PyMinor))\.\d+\+$([regex]::Escape($latest.tag))-x86_64-pc-windows-msvc-install_only\.tar\.gz$"
    $asset = $release.assets | Where-Object { $_.name -match $pattern } | Select-Object -First 1
    if (-not $asset) {
        Fail "No Windows x86_64 install_only asset for Python $PyMinor in release $($latest.tag)."
    }
    Write-Info "Selected: $($asset.name)"
    return [pscustomobject]@{
        Url      = $asset.browser_download_url
        FileName = $asset.name
        Tag      = $latest.tag
    }
}

function Invoke-Download {
    param(
        [string]$Url,
        [string]$OutFile,
        [string]$Description
    )

    if (Test-Path $OutFile) {
        Write-Info "$Description already cached at $OutFile"
        return
    }
    Write-Info "Downloading $Description"
    Write-Info "  $Url"
    $tmp = "$OutFile.partial"
    if (Test-Path $tmp) { Remove-Item -LiteralPath $tmp -Force }
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $tmp
    Move-Item -LiteralPath $tmp -Destination $OutFile -Force
}

# ---------------------------------------------------------------
# 2. Download & extract Python
# ---------------------------------------------------------------
if (-not (Test-Path (Join-Path $PythonDir 'python.exe'))) {
    Write-Step "Installing portable Python $PythonVersion"
    $pyAsset = Get-PbsAssetUrl -PyMinor $PythonVersion
    $pyArchive = Join-Path $DownloadDir $pyAsset.FileName
    Invoke-Download -Url $pyAsset.Url -OutFile $pyArchive -Description "Python $PythonVersion"

    $pyExtract = Join-Path $RuntimeDir '_python_extract'
    if (Test-Path $pyExtract) { Remove-Item -LiteralPath $pyExtract -Recurse -Force }
    New-Item -ItemType Directory -Path $pyExtract | Out-Null

    Write-Info "Extracting Python..."
    & tar.exe -xzf $pyArchive -C $pyExtract
    if ($LASTEXITCODE -ne 0) { Fail "tar failed to extract $pyArchive" }

    # Archive layout is: python/ (the actual install_only root)
    $extractedRoot = Join-Path $pyExtract 'python'
    if (-not (Test-Path $extractedRoot)) {
        Fail "Unexpected archive layout in $pyArchive"
    }
    Move-Item -LiteralPath $extractedRoot -Destination $PythonDir -Force
    Remove-Item -LiteralPath $pyExtract -Recurse -Force
    Write-Ok "Python installed at $PythonDir"
} else {
    Write-Step "Python already installed at $PythonDir (skipping)"
}

$pyExe = Join-Path $PythonDir 'python.exe'
if (-not (Test-Path $pyExe)) { Fail "python.exe missing at $pyExe" }

& $pyExe --version

# ---------------------------------------------------------------
# 3. Create venv
# ---------------------------------------------------------------
if (-not (Test-Path (Join-Path $VenvDir 'Scripts\python.exe'))) {
    Write-Step "Creating venv at $VenvDir"
    & $pyExe -m venv $VenvDir
    if ($LASTEXITCODE -ne 0) { Fail "venv creation failed" }
} else {
    Write-Step "venv already exists at $VenvDir (skipping)"
}

$venvPy  = Join-Path $VenvDir 'Scripts\python.exe'
$venvPip = @($venvPy, '-m', 'pip')

Write-Step "Upgrading pip / setuptools / wheel"
& $venvPy -m pip install --upgrade pip setuptools wheel
if ($LASTEXITCODE -ne 0) { Fail "Failed to upgrade pip." }

# ---------------------------------------------------------------
# 4. Install PyTorch (backend-specific) then WhisperX
# ---------------------------------------------------------------
Write-Step "Installing PyTorch ($Backend)"
$torchSpec = 'torch~=2.8.0', 'torchaudio~=2.8.0', 'torchvision~=0.23.0'
switch ($Backend) {
    'cuda' { $torchIndex = 'https://download.pytorch.org/whl/cu128' }
    'cpu'  { $torchIndex = 'https://download.pytorch.org/whl/cpu' }
}

& $venvPy -m pip install --index-url $torchIndex --extra-index-url https://pypi.org/simple @torchSpec
if ($LASTEXITCODE -ne 0) { Fail "torch install failed (index=$torchIndex)." }

Write-Step "Installing WhisperX and dependencies"
& $venvPy -m pip install whisperx
if ($LASTEXITCODE -ne 0) { Fail "whisperx install failed." }

# ---------------------------------------------------------------
# 5. Download & extract ffmpeg
# ---------------------------------------------------------------
$ffmpegBin = Join-Path $FfmpegDir 'bin\ffmpeg.exe'
if (-not (Test-Path $ffmpegBin)) {
    Write-Step "Installing ffmpeg"
    $ffmpegUrl  = 'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip'
    $ffmpegZip  = Join-Path $DownloadDir 'ffmpeg-release-essentials.zip'
    Invoke-Download -Url $ffmpegUrl -OutFile $ffmpegZip -Description 'ffmpeg essentials build'

    $ffmpegExtract = Join-Path $RuntimeDir '_ffmpeg_extract'
    if (Test-Path $ffmpegExtract) { Remove-Item -LiteralPath $ffmpegExtract -Recurse -Force }
    Expand-Archive -LiteralPath $ffmpegZip -DestinationPath $ffmpegExtract -Force

    $extractedFf = Get-ChildItem -LiteralPath $ffmpegExtract -Directory | Select-Object -First 1
    if (-not $extractedFf) { Fail "ffmpeg archive layout unexpected." }

    if (Test-Path $FfmpegDir) { Remove-Item -LiteralPath $FfmpegDir -Recurse -Force }
    Move-Item -LiteralPath $extractedFf.FullName -Destination $FfmpegDir -Force
    Remove-Item -LiteralPath $ffmpegExtract -Recurse -Force
    Write-Ok "ffmpeg installed at $FfmpegDir"
} else {
    Write-Step "ffmpeg already installed (skipping)"
}

# ---------------------------------------------------------------
# 6. Persist install metadata
# ---------------------------------------------------------------
$metaPath = Join-Path $RuntimeDir 'install.json'
$meta = [pscustomobject]@{
    backend       = $Backend
    pythonVersion = $PythonVersion
    installedAt   = (Get-Date).ToString('o')
}
$meta | ConvertTo-Json | Set-Content -Path $metaPath -Encoding UTF8

# ---------------------------------------------------------------
# 7. Smoke tests
# ---------------------------------------------------------------
Write-Step "Verifying installation"
$smokeScript = @'
import os, sys
print(f"python   : {sys.version.split()[0]}")
import torch
print(f"torch    : {torch.__version__}")
print(f"cuda     : available={torch.cuda.is_available()} count={torch.cuda.device_count()}")
import whisperx  # noqa: F401
import importlib.metadata as md
print(f"whisperx : {md.version('whisperx')}")
import faster_whisper, ctranslate2
print(f"f-whisper: {faster_whisper.__version__}")
print(f"ctrans2  : {ctranslate2.__version__}")
'@
$smokePath = Join-Path $env:TEMP 'whisperx_smoke.py'
$smokeScript | Set-Content -Path $smokePath -Encoding UTF8
& $venvPy -X utf8 $smokePath
$smokeRc = $LASTEXITCODE
Remove-Item -LiteralPath $smokePath -Force -ErrorAction SilentlyContinue
if ($smokeRc -ne 0) { Fail "Smoke test failed (rc=$smokeRc)." }

Write-Step "All done!"
Write-Host @"

Next steps:
  - Double-click WhisperX.bat to launch the GUI.
  - Or drag a media file onto WhisperX-CLI.bat for fast CLI transcription.
  - For speaker diarization, generate a Hugging Face access token at
    https://huggingface.co/settings/tokens and accept the user agreement at
    https://huggingface.co/pyannote/speaker-diarization-community-1
    Paste the token into the GUI's "Hugging Face token" field; it will be
    saved in config.json next to the executable.
"@
