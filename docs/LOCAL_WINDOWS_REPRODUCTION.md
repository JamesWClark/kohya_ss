# Reproducing the JamesWClark Windows Training Instance

This document describes the current Windows setup after merging upstream v28.2. It is separate from the general installation guides because it covers offline launch and the fork's RTX 3090 Ti workflow. The Python 3.10/Torch 2.7 runtime was qualified before this merge and is not used by the current launcher.

## Current Runtime

- Windows 10/11 x64
- Python 3.11, managed by `uv` from the repository's `.python-version`
- NVIDIA RTX 3090 Ti, 24 GB VRAM, compute capability 8.6
- 64 GB system RAM
- NVIDIA driver R570 or newer for the locked CUDA 12.8 Torch build
- Dependencies are pinned by `pyproject.toml` and `uv.lock`; Windows NVIDIA uses Torch 2.11, torchvision 0.26, and xFormers 0.0.35

The CUDA runtime ships with the Torch wheel. Do not copy toolkit or cuDNN DLLs into `.venv`. The updated dependency stack has not yet been benchmarked against the previous qualified runtime.

## Source Revisions

The current checkout snapshot is:

```text
kohya_ss root: 9a4ba630 (local merge of upstream/master)
sd-scripts:    88ff6b5391e89822d0463df8769591273d0d28b1 (v0.13.1)
```

The `sd-scripts` revision is a git submodule. A reproducible clone must use `--recurse-submodules` and must preserve the recorded submodule gitlink. Do not replace it with the moving upstream branch.

The root merge and any local changes must be pushed to the fork before a fresh clone can reproduce this snapshot.

## Fresh Windows Checkout

Run these commands from PowerShell. Use a new path; do not install into an existing Forge or ComfyUI virtual environment.

```powershell
git clone --recurse-submodules https://github.com/JamesWClark/kohya_ss.git E:\Forge\kohya_ss
Set-Location E:\Forge\kohya_ss
git submodule update --init --recursive
```

Before training, verify the source state:

```powershell
git rev-parse HEAD
git -C sd-scripts rev-parse HEAD
git status --short
git submodule status
```

The root and submodule revisions should match the Source Revisions section when cloning this snapshot. A clean status is expected for a reproducible clone.

## Runtime Installation

The current project requires Python 3.11 and uses `pyproject.toml` plus `uv.lock` as the dependency source of truth. Install `uv`, then run this once while connected to the internet:

```powershell
uv sync --locked --link-mode=copy --index-strategy unsafe-best-match
```

This creates `.venv`, downloads Python 3.11 if needed, and installs the locked Windows CUDA dependencies. The legacy `venv` and `requirements_pytorch_windows.txt` are not used by the current launcher; the old Python 3.10/Torch 2.7 environment is incompatible with the merged project.

For a machine that must remain offline from the start, its uv cache must already contain the required Python interpreter and locked packages. Otherwise, provision once while connected before disconnecting.

## Launching Safely

Use the repository launcher from its own directory:

```powershell
Set-Location E:\Forge\kohya_ss
.\gui.bat
```

`gui.bat` clears inherited Python environment overrides, sets `UV_OFFLINE=1`, `HF_HUB_OFFLINE=1`, and `TRANSFORMERS_OFFLINE=1`, then runs `uv run --offline --locked`. It uses the existing `.venv` and does not install or update packages at launch. `gui-uv.bat` is the upstream convenience launcher and may access the network to create or update the environment.

Hugging Face model downloads are disabled by `gui.bat`; models needed by selected features must already be in the local cache. An offline clone also needs its pinned `sd-scripts` submodule initialized and its uv cache populated before launch.

## Previous Training Qualification

The following max-norm timings and validation apply to the pre-merge Python 3.10/Torch 2.7 runtime only. Re-run the same comparison before claiming equivalent performance for the current lockfile.

The optimized max-norm implementation keeps the ratio calculation and adapter scaling on the GPU, reuses the first norm reduction, and transfers only final display statistics. It preserves the existing `scale_weight_norms` behavior; it does not disable max-norm regularization or change its schedule.

The optimization was regression-tested against the original implementation across CPU/CUDA, FP32/FP16/BF16, linear/1x1/3x3 adapters, zero/small/scaled weights, and repeated calls. A synthetic rank-256 CUDA benchmark reduced the regularization phase from 10.316 ms to 8.138 ms. This is a phase measurement, not a guarantee of the same whole-training improvement.

The v3 SDXL LoRA preset enables text-encoder output caching only when the text encoder is not being trained. Static captions, no caption shuffle, and no caption dropout are required for this path. Do not apply this setting to v1-style runs that train the text encoder.

Do not use regularization images unless the recipe explicitly requires them. Their absence is valid for the promoted LoRA workflow and is independent of max-norm regularization.

## Validation Checklist

Run these checks after syncing the environment:

```powershell
uv run --offline --locked python -c "import gradio, pillow_jxl, torch, xformers; print(gradio.__version__, torch.__version__, torch.version.cuda, xformers.__version__)"
uv run --offline --locked pytest -q tests/
uv run --offline --locked python -B -m py_compile kohya_gui\dreambooth_gui.py kohya_gui\textual_inversion_gui.py kohya_gui\wd14_caption_gui.py
uv run --offline --locked python .\sd-scripts\finetune\tag_images_by_wd14_tagger.py --help
```

The checks run from the locked `.venv` without network access. The WD14 help check must exit without downloading a model.

For an actual training comparison, use the same model, dataset, buckets, preset, seed, and GPU workload. Record warm steady-state step time, peak dedicated/shared VRAM, loss behavior, output quality, and resume behavior. Do not compare a cached v3 run with a text-encoder-training v1 run as though they were equivalent recipes.

## Publishing Checklist

Before a fresh clone can reproduce local fork changes:

1. Review `git status`, `git diff`, and the `sd-scripts` gitlink.
2. Commit the intended root changes. If the submodule gitlink changes, make sure that commit is reachable from its remote.
3. Push the root commit to the fork.
4. Clone into a new directory with `--recurse-submodules` and run the validation checklist.

Do not commit model files, generated captions, training outputs, virtual environments, setup logs, or personal datasets. Keep presets that contain personal paths out of public history unless those paths are intentionally part of the fork documentation.
