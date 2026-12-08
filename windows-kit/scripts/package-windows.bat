@echo off
REM  Zips the built app so it can be carried on a pen drive / Drive.
setlocal
cd /d "%~dp0.."
set SRC=build\windows\x64\runner\Release
if not exist "%SRC%\theainak.exe" (
  echo Build the app first: scripts\build-windows.bat
  pause
  exit /b 1
)
if not exist dist mkdir dist
powershell -NoProfile -Command "Compress-Archive -Path '%SRC%\*' -DestinationPath 'dist\The-Ainak-3.3.0-windows.zip' -Force"
echo Created dist\The-Ainak-3.3.0-windows.zip
pause
