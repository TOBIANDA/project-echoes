@echo off
setlocal
set "PROJ_DIR=%~dp0"
if "%PROJ_DIR:~-1%"=="\" set "PROJ_DIR=%PROJ_DIR:~0,-1%"
set "AUDIO_LATENCY_MS=10"
set "ECHOES_GODOT="
for /f "usebackq delims=" %%I in (`powershell -NoProfile -STA -ExecutionPolicy Bypass -File "%PROJ_DIR%\tools\find_godot.ps1" -ProjectDir "%PROJ_DIR%"`) do set "ECHOES_GODOT=%%I"
if not defined ECHOES_GODOT (
  echo.
  echo Godot 4 tidak ditemukan secara otomatis di PC ini.
  echo Silakan unduh Godot 4 di: https://godotengine.org/download/windows/
  echo Atau arahkan GODOT_PATH ke file Godot_v4*.exe kamu.
  echo.
  pause
  exit /b 1
)
if not exist "%ECHOES_GODOT%" (
  echo Godot tidak ditemukan: "%ECHOES_GODOT%"
  pause
  exit /b 1
)
cd /d "%PROJ_DIR%"
start "" /HIGH "%ECHOES_GODOT%" --path "%PROJ_DIR%" --audio-driver WASAPI --audio-output-latency %AUDIO_LATENCY_MS%
