@echo off
REM ==============================================================================
REM HelixEdge Windows Build & Packaging Script
REM
REM Prerequisites:
REM   - Flutter SDK installed and on PATH
REM   - Visual Studio 2022 with C++ desktop workload
REM   - Inno Setup 6+ installed (https://jrsoftware.org/isdl.php)
REM   - ISCC.exe on PATH (usually at C:\Program Files (x86)\Inno Setup 6\ISCC.exe)
REM
REM Usage:
REM   cd helixedge_frontend
REM   packaging\windows\build_windows.bat
REM ==============================================================================

echo.
echo ==========================================
echo  HelixEdge Windows Build ^& Packaging
echo ==========================================
echo.

REM Step 1: Build
echo [1/3] Building Flutter Windows release...
call flutter build windows --release
if errorlevel 1 (
    echo ERROR: Flutter build failed.
    exit /b 1
)
echo       Build complete.

REM Step 2: Create dist directory
echo [2/3] Preparing distribution...
if not exist "dist" mkdir dist

REM Step 3: Compile Inno Setup installer
echo [3/3] Compiling installer with Inno Setup...
where iscc >nul 2>nul
if errorlevel 1 (
    echo.
    echo WARNING: ISCC.exe not found on PATH.
    echo Please install Inno Setup 6 from https://jrsoftware.org/isdl.php
    echo Then run: "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" packaging\windows\helixedge_setup.iss
    echo.
    echo Alternatively, creating a portable .zip archive...
    
    powershell -Command "Compress-Archive -Path 'build\windows\x64\runner\Release\*' -DestinationPath 'dist\HelixEdge_1.0.0_win64_portable.zip' -Force"
    echo       Portable archive created: dist\HelixEdge_1.0.0_win64_portable.zip
) else (
    iscc packaging\windows\helixedge_setup.iss
    echo       Installer created: dist\HelixEdge_Setup_1.0.0.exe
)

echo.
echo Build complete! Check the dist\ directory.
echo.
pause
