@echo off
cd /d "%~dp0.."
powershell -NoProfile -ExecutionPolicy Bypass -File "tool\setup.ps1"
if errorlevel 1 (
  echo Setup FAILED. Copy the full error text and send it back.
  exit /b 1
)
