@echo off
rem Vuelve a crear los modelos de arte\ a partir de herramientas\blender\.
cd /d "%~dp0"
set BLENDER="%ProgramFiles%\Blender Foundation\Blender 4.5\blender.exe"
if not exist %BLENDER% (
	echo Falta Blender 4.5. Se instala con: winget install BlenderFoundation.Blender.LTS.4.5
	pause
	exit /b 1
)
%BLENDER% --background --factory-startup --python-exit-code 1 --python herramientas\blender\generar.py -- %*
if errorlevel 1 (pause & exit /b 1)
godot --headless --import
if errorlevel 1 pause
