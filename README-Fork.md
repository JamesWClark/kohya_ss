# JamesWClark Windows Training Fork

This fork includes a qualified Windows training setup for an RTX 3090 Ti (24 GB VRAM, 64 GB system RAM). Training jobs use the local Python environment for Accelerate and WD14 captioning, and LoRA max-norm regularization keeps statistics on the GPU to avoid repeated host synchronization.

The reproducible setup, exact Torch/CUDA/xFormers versions, pinned `sd-scripts` revision, cleanup rules, and validation checklist are documented in [docs/LOCAL_WINDOWS_REPRODUCTION.md](docs/LOCAL_WINDOWS_REPRODUCTION.md). The optimized runtime is Windows-specific; upstream Linux, macOS, Docker, and cloud installation paths remain unchanged.

## Syncing Upstream Changes

Add the original repository as `upstream` once. For each update, run the sync commands from the repository root while checked out on the fork branch you want to update. Make sure your working tree is clean before merging.

```powershell
# One-time setup
git remote add upstream https://github.com/bmaltais/kohya_ss.git

# Repeat for each update
git fetch upstream
git merge upstream/master
git push origin HEAD
```