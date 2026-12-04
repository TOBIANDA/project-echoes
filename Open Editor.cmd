@echo off
setlocal
set "ECHOES_GODOT=C:\Users\kuahs\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64.exe"
if defined GODOT_PATH set "ECHOES_GODOT=%GODOT_PATH%"
if not exist "%ECHOES_GODOT%" (
  echo Godot tidak ditemukan: %ECHOES_GODOT%
  pause
  exit /b 1
)
set "PROJ_DIR=%~dp0"
if "%PROJ_DIR:~-1%"=="\" set "PROJ_DIR=%PROJ_DIR:~0,-1%"
cd /d "%PROJ_DIR%"
start "" "%ECHOES_GODOT%" --editor --path "%PROJ_DIR%"
