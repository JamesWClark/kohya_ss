# JamesWClark Windows Training Fork

This fork carries Windows training changes for an RTX 3090 Ti (24 GB VRAM, 64 GB system RAM). The previous Python 3.10/Torch 2.7 qualification predates the merge to upstream v28.2; the current runtime is defined by `pyproject.toml` and `uv.lock` and has not yet been performance-requalified.

See [docs/LOCAL_WINDOWS_REPRODUCTION.md](docs/LOCAL_WINDOWS_REPRODUCTION.md) for runtime setup, offline launch behavior, source revisions, and validation.

## First-Time Setup and Offline Launch

The current project requires Python 3.11 and installs dependencies from `uv.lock`. On a connected machine, provision the environment once from the repository root:

```powershell
uv sync --locked --link-mode=copy --index-strategy unsafe-best-match
```

After that completes, start the GUI with `.\gui.bat` while offline. The launcher disables uv and Hugging Face network access and uses the existing locked environment. A fresh machine that has never been provisioned needs the Python interpreter and packages in its uv cache before it can sync without internet. Model-dependent features also need their model files cached locally.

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