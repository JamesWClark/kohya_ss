@echo off
setlocal
cd /d "%~dp0"
set "VIRTUAL_ENV="
set "PYTHONHOME="
set "PYTHONPATH="
set "HF_HUB_OFFLINE=1"
set "TRANSFORMERS_OFFLINE=1"
set "UV_OFFLINE=1"
set "PYTHONUTF8=1"

where uv >nul 2>nul
if errorlevel 1 (
	echo uv is required. Install uv and sync this project while online before launching offline.
	exit /b 1
)

uv run --offline --locked --link-mode=copy --index-strategy unsafe-best-match kohya_gui.py %*
exit /b %errorlevel%
