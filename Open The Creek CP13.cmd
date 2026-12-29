@echo off
setlocal
py -3 "%~dp0scripts\dev.py" godot --scene res://scenes/dev/world/World.tscn %*
if errorlevel 1 (
  echo Unable to launch The Creek. Check GODOT_BIN and Python 3.
  pause
  exit /b 1
)
