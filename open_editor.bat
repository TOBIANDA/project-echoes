@echo off
setlocal
set "ECHOES_GODOT=C:\Users\kuahs\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64.exe"
if defined GODOT_PATH set "ECHOES_GODOT=%GODOT_PATH%"

if not exist "%ECHOES_GODOT%" (
  echo Godot tidak ditemukan di: "%ECHOES_GODOT%"
  echo Set environment variable GODOT_PATH ke lokasi executable Godot 4.7.
  pause
  exit /b 1
)

cd /d "%~dp0"
start "" "%ECHOES_GODOT%" --editor --path "."
