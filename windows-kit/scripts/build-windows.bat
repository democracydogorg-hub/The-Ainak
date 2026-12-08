@echo off
REM ===================================================================
REM  The Ainak - build the Windows desktop app (.exe)
REM  Run this ONCE on a Windows 10/11 PC that has Flutter installed.
REM  It produces: build\windows\x64\runner\Release\  (the whole folder
REM  is the app - copy it anywhere, e.g. C:\TheAinak, and run theainak.exe)
REM ===================================================================
setlocal
cd /d "%~dp0.."

where flutter >nul 2>nul
if errorlevel 1 (
  echo.
  echo Flutter was not found on this PC.
  echo Install it first:  https://docs.flutter.dev/get-started/install/windows
  echo then open a NEW Command Prompt and run this file again.
  pause
  exit /b 1
)

echo Checking the Windows toolchain...
flutter doctor
echo.
echo Building the release app (this takes 3-8 minutes the first time)...
flutter pub get
flutter build windows --release
if errorlevel 1 (
  echo.
  echo BUILD FAILED - see the messages above.
  pause
  exit /b 1
)

echo.
echo Done. The app is here:
echo   %CD%\build\windows\x64\runner\Release\theainak.exe
echo.
echo Copy the WHOLE Release folder to the shop PC, for example:
echo   C:\TheAinak\        and make a desktop shortcut to theainak.exe
echo.
pause
