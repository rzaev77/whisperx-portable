# WhisperX Portable

Portable Windows distribution of [WhisperX](https://github.com/m-bain/whisperx) — fast automatic speech recognition with word-level timestamps and speaker diarization.

This repository is **not a fork** of WhisperX. It is a thin packaging layer:

- `setup.bat` downloads a portable Python runtime, ffmpeg, PyTorch with CUDA 12.8 wheels and the upstream `whisperx` package from PyPI.
- `WhisperX.bat` launches a small Tkinter GUI that wraps the `whisperx` CLI.
- After `setup.bat` finishes, the entire folder is self-contained: copy it to any 64-bit Windows machine with an NVIDIA driver and run it without installing anything system-wide.

> Tested with `whisperx==3.8.x`, `torch~=2.8.0` (cu128). RU/EN UI hints. CPU fallback supported.

---

## Quick start

1. Download or clone this repository, e.g. as a ZIP.
2. Extract anywhere (the path may contain spaces but **must not** contain non-ASCII characters).
3. Double-click `setup.bat`. The first run downloads ~3–5 GB into `runtime/` and `models/` and may take 10–30 minutes depending on your network.
4. When it finishes, double-click `WhisperX.bat` to launch the GUI. Pick a media file and click **Transcribe**.

The drag-and-drop launcher `WhisperX-CLI.bat` accepts files dropped onto it and writes outputs to `output/`.

## Requirements

| Component | Recommended |
| --- | --- |
| Windows | 10 1809 / 11, 64-bit |
| RAM | 8 GB (for `small`), 16 GB+ (for `large-v3`) |
| GPU (optional) | NVIDIA with driver R555+ for CUDA 12.8 wheels (any RTX or ≥GTX 10-series) |
| Disk | ~6 GB after `setup.bat`, plus model cache |

CPU-only mode is available via `setup.bat /Backend cpu` (see [INSTALL.md](docs/INSTALL.md)).

## What gets installed

After running `setup.bat`, the layout is:

```
whisperx-portable/
├── setup.bat
├── WhisperX.bat
├── WhisperX-CLI.bat
├── tools/                 # installer + launcher helpers
├── gui/                   # Tkinter GUI source
├── runtime/
│   ├── python/            # python-build-standalone (portable Python)
│   ├── venv/              # virtualenv with whisperx and deps
│   ├── ffmpeg/            # bundled ffmpeg
│   └── install.json       # backend metadata
├── models/                # HF / faster-whisper model cache
├── output/                # default output directory
└── config.json            # last-used GUI settings
```

Model files are cached under `models/` so they never leak into `%USERPROFILE%`. Move the folder anywhere — paths are resolved relative to the launcher.

## Speaker diarization (optional)

Diarization uses [pyannote](https://huggingface.co/pyannote/speaker-diarization-community-1) which is a gated Hugging Face model:

1. Create a [Hugging Face account](https://huggingface.co/join).
2. Visit the [model page](https://huggingface.co/pyannote/speaker-diarization-community-1) and accept the user agreement.
3. Generate a [read-scope token](https://huggingface.co/settings/tokens).
4. Paste the token into the **HF token** field in the GUI. It will be saved in `config.json`.

## CLI usage

You can also use WhisperX from the command line. The `WhisperX-CLI.bat` wrapper sets up the environment for you:

```bat
REM Drag-and-drop a file onto WhisperX-CLI.bat, or:
WhisperX-CLI.bat input.mp3 --model large-v3 --language ru --output_format srt
```

For the full flag list:

```bat
WhisperX-CLI.bat
```

## Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md). The most common issues are:

- **`Could not load library cudnn_*.dll`** — your NVIDIA driver is older than R555. Update to a recent driver from nvidia.com or rebuild the bundle with `setup.bat /Backend cpu`.
- **`Out of memory`** — pick a smaller model or set `compute_type=int8` and `batch_size=4` in the GUI.
- **`Could not download model`** — check `models/huggingface/` for half-downloaded files; delete them and retry. Some models (diarization) require a HF token.

## Acknowledgements

- WhisperX by [Max Bain](https://github.com/m-bain/whisperX) — the engine that does the actual work.
- [faster-whisper](https://github.com/SYSTRAN/faster-whisper) and [CTranslate2](https://github.com/OpenNMT/CTranslate2) for the fast inference backend.
- [pyannote-audio](https://github.com/pyannote/pyannote-audio) for VAD and diarization.
- [python-build-standalone](https://github.com/astral-sh/python-build-standalone) for the portable CPython.
- [gyan.dev](https://www.gyan.dev/ffmpeg/builds/) for the Windows ffmpeg builds.

## License

This bundle is BSD-2-Clause (see `LICENSE`). All third-party components retain their original licenses; ffmpeg is the LGPL "essentials" build by default.
