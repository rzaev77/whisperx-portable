# Troubleshooting

## `setup.bat` fails

### `tar.exe was not found`

Windows 10 1803+ ships `tar.exe` in `C:\Windows\System32\`. If your system is older, install GNU tar (e.g. via Git for Windows) and ensure it is on `PATH`, then re-run `setup.bat`.

### `Could not list python-build-standalone assets`

The installer fetches the latest portable Python build from GitHub. If you are behind a proxy, set `HTTPS_PROXY` before running `setup.bat`. If GitHub is unreachable, you can also pre-place a downloaded archive into `downloads/` and pass `-Force`.

### Antivirus blocks the download

Some antivirus tools quarantine the PyTorch CUDA wheel because of cuDNN DLLs. Whitelist the project folder, then re-run `setup.bat /Force`.

## Runtime errors (GUI / CLI)

### `Could not load library cudnn_cnn_infer64_8.dll` (or similar)

Your NVIDIA driver is older than the CUDA 12.8 wheels expect. Either:

1. Update the driver to R555 or newer from [nvidia.com/Download](https://www.nvidia.com/Download/index.aspx), or
2. Re-install with the CPU backend:
   ```bat
   powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Backend cpu -Force
   ```

### `RuntimeError: CUDA out of memory`

Pick a smaller configuration in the GUI:

- `compute_type` → `int8`
- `batch_size` → `4` or `2`
- `model` → `medium` or `small`

The `large-v3` model needs ~10 GB VRAM at default settings.

### `Could not load model … from …huggingface…`

- For diarization: confirm you accepted the user agreement at <https://huggingface.co/pyannote/speaker-diarization-community-1> and pasted the token in the GUI.
- For alignment models: some Hugging Face wav2vec2 models are gated. Click the model card and accept the agreement.
- A half-downloaded model can poison the cache; remove `models/huggingface/hub/<repo>/blobs/*.partial` and retry.

### Output is silent or transcribes a hum

WhisperX needs the file to be decodable by ffmpeg. Try `ffprobe input.ext` from the bundled ffmpeg:

```bat
call tools\env.bat
ffprobe path\to\file.ext
```

If ffprobe fails, the codec is unusual; convert the file first.

### The GUI window does not appear

Check `runtime/install.json` exists; if not, run `setup.bat`. If it exists, run the GUI from a console to see the traceback:

```bat
call tools\env.bat
"%PYTHON_EXE%" -X utf8 gui\app.py
```

### `tcl/tk` import error

The portable Python build includes Tk by default. If you replaced `runtime/python/` manually with a non-Tk build, re-run `setup.bat /Force`.

## Diagnostics

### Show what is installed

```bat
call tools\env.bat
"%PYTHON_EXE%" -m pip list
"%PYTHON_EXE%" -c "import torch; print(torch.__version__, torch.cuda.is_available())"
```

### Reset everything

```bat
powershell -ExecutionPolicy Bypass -File tools\setup.ps1 -Force
```

This wipes `runtime/` (Python, venv, ffmpeg) but keeps `models/` and `config.json`.

### Wipe the model cache

```bat
rmdir /s /q models
```

Models will be re-downloaded on next use.

## Getting help

For problems that come from upstream WhisperX (e.g. transcription quality, language support), open an issue against [m-bain/whisperX](https://github.com/m-bain/whisperX).

For problems specific to this portable bundle (setup.bat, the launchers, the GUI), open an issue here.
