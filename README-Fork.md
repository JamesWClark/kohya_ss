# JamesWClark Windows Training Fork

This fork combines the current upstream application with a qualified Windows runtime for an NVIDIA RTX 3090 Ti. Training tabs use the active Python interpreter for Accelerate, the Windows launcher does not mutate the environment at startup, and LoRA max-norm regularization avoids repeated GPU-to-CPU synchronization.

See [docs/LOCAL_WINDOWS_REPRODUCTION.md](docs/LOCAL_WINDOWS_REPRODUCTION.md) for source revisions, installation, validation, and publication details.

## Syncing Upstream Changes

Add the original repository as `upstream` once. For each update after that, run the sync commands from the repository root while checked out on the fork branch you want to update. Make sure your working tree is clean before merging.

```powershell
# One-time setup
git remote add upstream https://github.com/bmaltais/kohya_ss.git

# Repeat for each update
git fetch upstream
git merge upstream/master
git push origin HEAD
```