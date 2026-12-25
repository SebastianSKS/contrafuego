@echo off
cd /d "%~dp0"
echo Corriendo las pruebas. Tarda cerca de dos minutos...
godot --headless --import >nul 2>&1
godot --headless --path . -s pruebas/correr.gd
if "%1"=="" pause
