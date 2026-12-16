@echo off
setlocal
title Win11 Gaming Optimization - Apply

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo Running Apply-GamingOptimization.ps1...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Apply-GamingOptimization.ps1"
set "EXIT_CODE=%errorlevel%"
echo.
if %EXIT_CODE% equ 0 (
    echo Optimization applied successfully.
) else (
    echo Script exited with code %EXIT_CODE%.
)
pause
exit /b %EXIT_CODE%
