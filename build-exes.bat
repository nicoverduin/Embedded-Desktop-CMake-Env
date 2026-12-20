@echo off
setlocal
cd /d "%~dp0"

:: ==============================================================================
:: CONFIGURATIE: Pad naar jouw Python executable
:: ==============================================================================
set PYTHON_EXE="C:\Program Files\Python311\python.exe"

echo =================================================================
echo   Bouwen van DevEnv_Installer.exe en Create_Project.exe
echo =================================================================

:: 1. Bouw DevEnv_Installer.exe
echo [1/3] Bouwen van DevEnv_Installer.exe...
%PYTHON_EXE% -m PyInstaller --onefile --console --name DevEnv_Installer "Releases\env_installer.py"
if %errorlevel% neq 0 (
    echo [FOUT] Bouwen van DevEnv_Installer.exe is mislukt!
    pause
    exit /b 1
)

:: 2. Bouw Create_Project.exe
echo [2/3] Bouwen van Create_Project.exe...
%PYTHON_EXE% -m PyInstaller --onefile --console --name Create_Project "Releases\create_project.py"
if %errorlevel% neq 0 (
    echo [FOUT] Bouwen van Create_Project.exe is mislukt!
    pause
    exit /b 1
)

:: 3. Kopieer de .exe bestanden naar de hoofdmap en ruim tijdelijke bestanden op
echo [3/3] Kopieren naar hoofdmap en opruimen...
copy /Y "dist\DevEnv_Installer.exe" "DevEnv_Installer.exe" >nul
copy /Y "dist\Create_Project.exe" "Create_Project.exe" >nul

if exist "build" rmdir /s /q "build"
if exist "dist" rmdir /s /q "dist"
if exist "DevEnv_Installer.spec" del /q "DevEnv_Installer.spec"
if exist "Create_Project.spec" del /q "Create_Project.spec"

echo.
echo =================================================================
echo   SUCCES! Beide .exe bestanden staan nu in de hoofdmap:
echo   - %CD%\DevEnv_Installer.exe
echo   - %CD%\Create_Project.exe
echo =================================================================
pause
