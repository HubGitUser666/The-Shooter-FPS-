@echo off
REM Build The Shooter (FPS) 1.0.0 for Windows
REM Original build commands (npm install && npm run build) now run inside
REM build.ps1 through a hidden PowerShell process with a graphical progress UI.
REM This launcher starts build.vbs (windowless) so no CMD/console window appears.
start "" wscript.exe "%~dp0build.vbs"
exit
