@echo off
cd /d "%~dp0"
if not exist .godot godot --headless --import
godot --path . %*
if errorlevel 1 pause
