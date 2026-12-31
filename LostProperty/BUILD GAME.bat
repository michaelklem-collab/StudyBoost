@echo off
title Lost Property - building
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Tools\build.ps1"
echo.
pause
