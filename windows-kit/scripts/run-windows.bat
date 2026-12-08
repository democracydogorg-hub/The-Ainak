@echo off
REM  Development run: opens the app straight from source (no packaging).
cd /d "%~dp0.."
flutter pub get
flutter run -d windows
pause
