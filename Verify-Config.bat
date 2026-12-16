@echo off
setlocal
title Win11 Gaming Optimization - Verify Config

echo Verifying current Windows gaming configuration...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Verify-SystemConfig.ps1"
echo.
pause
