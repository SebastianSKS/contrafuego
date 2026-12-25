@echo off
cd /d "%~dp0"
godot --headless --import >nul 2>&1
godot --headless --path . -s pruebas/correr.gd
if "%1"=="" pause
