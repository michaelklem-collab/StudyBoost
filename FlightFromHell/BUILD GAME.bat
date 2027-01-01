@echo off
title The Flight From Hell - building
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Tools\build.ps1"
echo.
pause
