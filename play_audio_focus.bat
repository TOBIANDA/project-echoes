@echo off
setlocal

REM === Konfigurasi Audio-Focused Gameplay (Project: Echoes) ===
set "ECHOES_GODOT=C:\Users\kuahs\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64.exe"
if defined GODOT_PATH set "ECHOES_GODOT=%GODOT_PATH%"

REM Latency audio output dalam milidetik (default Godot: 15 ms).
REM 10 ms lebih responsif untuk rhythm; naikkan ke 15 jika suara crackle.
set "AUDIO_LATENCY_MS=10"

if not exist "%ECHOES_GODOT%" (
  echo Godot tidak ditemukan di: "%ECHOES_GODOT%"
  echo Set environment variable GODOT_PATH ke lokasi executable Godot 4.7.
  pause
  exit /b 1
)

cd /d "%~dp0"
start "" /HIGH "%ECHOES_GODOT%" --path "." --audio-driver WASAPI --audio-output-latency %AUDIO_LATENCY_MS%
