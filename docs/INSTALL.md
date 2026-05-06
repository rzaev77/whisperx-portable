# Installation guide

## TL;DR

```bat
setup.bat
```

Runs the default install: Python 3.12 + PyTorch with CUDA 12.8 + WhisperX + ffmpeg.

## Backends

The installer accepts a `/Backend` parameter:

| Command | Result |
| --- | --- |
| `setup.bat` (no args) | CUDA 12.8 wheels — needs NVIDIA driver R555+ |
| `powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Backend cpu` | CPU-only PyTorch wheels |
| `powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Backend auto` | picks `cuda` if `nvidia-smi` works, otherwise `cpu` |
| `powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Backend cuda -PythonVersion 3.11` | use Python 3.11 instead of 3.12 |
| `powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Force` | wipe `runtime/` and re-install |

## What `setup.bat` does

1. Reads the latest `python-build-standalone` release metadata.
2. Downloads `cpython-3.X.Y+TAG-x86_64-pc-windows-msvc-install_only.tar.gz` and extracts to `runtime/python/`.
3. Creates a virtualenv at `runtime/venv/`.
4. Upgrades pip / setuptools / wheel.
5. Installs PyTorch from the chosen backend index (`https://download.pytorch.org/whl/cu128` or `/cpu`).
6. `pip install whisperx` from PyPI — this pulls `faster-whisper`, `ctranslate2`, `pyannote-audio`, `transformers`, etc.
7. Downloads the `ffmpeg-release-essentials.zip` build from gyan.dev and extracts to `runtime/ffmpeg/`.
8. Runs a smoke test that imports torch and whisperx and prints the CUDA availability flag.

The installer is idempotent — re-running it skips already-installed components. Use `-Force` to start over.

## Network considerations

`setup.bat` makes outbound HTTPS calls to:

- `raw.githubusercontent.com`
- `api.github.com`
- `github.com` and `objects.githubusercontent.com` (release downloads)
- `download.pytorch.org`
- `pypi.org` and `files.pythonhosted.org`
- `huggingface.co` and `cdn-lfs.huggingface.co` (when the GUI downloads a model)
- `www.gyan.dev` and `github.com` (ffmpeg redirect)

Behind a corporate proxy, set `HTTP_PROXY` / `HTTPS_PROXY` before running `setup.bat`.

## Disk usage

Approximate sizes after install:

| Path | Size |
| --- | --- |
| `runtime/python/` | ~150 MB |
| `runtime/venv/` (CUDA) | ~3.5 GB |
| `runtime/venv/` (CPU)  | ~700 MB |
| `runtime/ffmpeg/` | ~150 MB |
| `models/` after first transcription with `large-v3` | ~3 GB |

## Updating WhisperX

To pull a newer `whisperx` version without re-running setup:

```bat
call tools\env.bat
"%PYTHON_EXE%" -m pip install --upgrade whisperx
```

Or wipe and reinstall: `setup.bat /Force` (PowerShell needs `-Force`).

## Moving to another machine

After a successful `setup.bat`, the entire folder (including `runtime/`, `models/` and `config.json`) is portable. Copy it to a USB stick or another PC. The launcher batch files build PATH from their own location, so nothing depends on the original install path.

The only requirement on the target machine is an NVIDIA driver new enough for the CUDA wheels you installed (R555+ for CUDA 12.8). For CPU-only builds there is no extra requirement.
