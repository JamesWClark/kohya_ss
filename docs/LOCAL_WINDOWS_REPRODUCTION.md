# Reproducing the JamesWClark Windows Training Instance

This document describes the promoted Windows training instance in this fork. It is intentionally separate from the general Kohya installation guides because it pins a specific runtime for an RTX 3090 Ti rather than describing every supported platform.

## Qualified Machine

- Windows 10/11 x64
- Python 3.10.11 x64
- NVIDIA RTX 3090 Ti, 24 GB VRAM, compute capability 8.6
- 64 GB system RAM
- NVIDIA driver 595.97 or a later driver that supports the selected CUDA runtime
- CUDA toolkit 13.0 may be installed globally for other projects; it is not the runtime used by this Torch wheel

The installed Torch wheel carries CUDA 12.8 and cuDNN 9.7.1. Do not copy toolkit or cuDNN DLLs into the virtual environment. The NVIDIA driver and the Torch wheel runtime are separate concerns.

## Source Revisions

The current promoted checkout was based on:

```text
kohya_ss root: 4161d1d (v25.2.1)
sd-scripts:    3e6935a07edcb944407840ef74fcaf6fcad352f7
```

The `sd-scripts` revision is a git submodule. A reproducible clone must use `--recurse-submodules` and must preserve the recorded submodule gitlink. Do not replace it with the moving upstream branch.

The production checkout contains local changes that must be committed and pushed to `https://github.com/JamesWClark/kohya_ss.git` before a fresh clone can reproduce them automatically. Until those changes are committed, this document is a manifest for the promoted working tree, not a claim that the remote fork already contains the optimization.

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

The root and submodule revisions should match the Source Revisions section after the optimized changes have been committed. A clean status is expected for a reproducible clone.

## Runtime Installation

Install Python 3.10.11 x64, then use the repository's isolated environment. The Windows requirements intentionally select the CUDA 12.8 Torch wheel:

```powershell
py -3.10 -m venv venv
& .\venv\Scripts\python.exe -m pip install --upgrade pip
& .\venv\Scripts\python.exe -m pip install -r requirements_pytorch_windows.txt
```

The qualified package set is:

```text
torch==2.7.0+cu128
torchvision==0.22.0+cu128
xformers==0.0.30
accelerate==1.12.0
transformers==4.44.2
diffusers==0.32.2
bitsandbytes==0.48.2
safetensors==0.4.4
numpy==1.26.4
```

The Windows requirements pin Torch, torchvision, and xFormers and set the PyTorch CUDA 12.8 index. A newer xFormers build is a separate benchmark candidate, not an automatic upgrade.

Do not install or copy these into the qualified environment:

- `torchaudio 2.1.0+cu118`, which is incompatible with Torch 2.7.0+cu128 and is not used by SDXL LoRA training.
- `nvidia-cudnn-cu11` or manually copied cuDNN 8 DLLs. Torch 2.7.0+cu128 supplies and reports cuDNN 9.7.1.
- A Triton 2.1.0 Windows wheel from the legacy setup menu. xFormers' available CUDA operators are sufficient for this workload.

TensorFlow, ONNX Runtime, bitsandbytes, and TensorBoard dependencies remain available for optional GUI, WD14 tagging, optimizer, and logging features. They are not all required by every training recipe.

## Launching Safely

Use the repository launcher from its own directory:

```powershell
Set-Location E:\Forge\kohya_ss
.\gui.bat
```

The launcher sets its working directory, clears inherited `PYTHONHOME` and `PYTHONPATH`, prepends the local Torch DLL directory, and invokes the local Python executable. It does not upgrade packages at startup.

Training tabs and WD14 captioning invoke Accelerate as:

```text
<local-python> -m accelerate.commands.launch
```

This avoids stale Windows `accelerate.exe` wrappers whose embedded interpreter path can survive a directory rename. If a copied environment has stale wrappers, regenerate them with:

```powershell
& .\venv\Scripts\python.exe -m pip install --force-reinstall --no-deps accelerate==1.12.0
```

## Training Behavior

The optimized max-norm implementation keeps the ratio calculation and adapter scaling on the GPU, reuses the first norm reduction, and transfers only final display statistics. It preserves the existing `scale_weight_norms` behavior; it does not disable max-norm regularization or change its schedule.

The optimization was regression-tested against the original implementation across CPU/CUDA, FP32/FP16/BF16, linear/1x1/3x3 adapters, zero/small/scaled weights, and repeated calls. A synthetic rank-256 CUDA benchmark reduced the regularization phase from 10.316 ms to 8.138 ms. This is a phase measurement, not a guarantee of the same whole-training improvement.

The v3 SDXL LoRA preset enables text-encoder output caching only when the text encoder is not being trained. Static captions, no caption shuffle, and no caption dropout are required for this path. Do not apply this setting to v1-style runs that train the text encoder.

Do not use regularization images unless the recipe explicitly requires them. Their absence is valid for the promoted LoRA workflow and is independent of max-norm regularization.

## Validation Checklist

Run these checks after cloning or changing the environment:

```powershell
& .\venv\Scripts\python.exe -m pip check
& .\venv\Scripts\python.exe -B -c "import torch, xformers, library; print(torch.__version__, torch.version.cuda, torch.backends.cudnn.version(), library.__file__)"
& .\venv\Scripts\python.exe -B -m py_compile kohya_gui\dreambooth_gui.py kohya_gui\finetune_gui.py kohya_gui\lora_gui.py kohya_gui\textual_inversion_gui.py kohya_gui\wd14_caption_gui.py
& .\venv\Scripts\accelerate.exe launch .\sd-scripts\finetune\tag_images_by_wd14_tagger.py --help
& .\venv\Scripts\python.exe -B .\test\test_max_norm_candidate.py
```

The runtime check should report Torch `2.7.0+cu128`, CUDA `12.8`, cuDNN `90701`, and a `library.__file__` inside this checkout. The WD14 command with `--help` must exit successfully without downloading a model.

For an actual training comparison, use the same model, dataset, buckets, preset, seed, and GPU workload. Record warm steady-state step time, peak dedicated/shared VRAM, loss behavior, output quality, and resume behavior. Do not compare a cached v3 run with a text-encoder-training v1 run as though they were equivalent recipes.

## Publishing Checklist

The local production tree was intentionally kept uncommitted while it was being qualified. Before a fresh clone can reproduce it:

1. Review `git diff` and `git diff --submodule=diff`.
2. Commit the root launcher, GUI, preset, test, and documentation changes.
3. Commit the `sd-scripts` submodule change in its own repository and update the root gitlink, or publish the required submodule revision where the root gitlink can resolve it.
4. Push the root commit and submodule commit to the fork.
5. Clone into a new directory with `--recurse-submodules` and run the validation checklist.

Do not commit model files, generated captions, training outputs, virtual environments, setup logs, or personal datasets. Keep presets that contain personal paths out of public history unless those paths are intentionally part of the fork documentation.
