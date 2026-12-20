@echo off
setlocal
cd /d "%~dp0"

:: ==============================================================================
:: CONFIGURATIE: Vul hieronder eenmalig jouw volledige GitHub repository URL in
:: Voorbeeld: set REPO_URL=https://github.com
:: ==============================================================================
set REPO_URL=https://github.com/nicoverduin/Embedded-Desktop-CMake-Env.git

if "%REPO_URL%"=="VUL_HIER_JOUW_GITHUB_URL_IN" (
    echo [FOUT] Open push_update.bat in Kladblok en vul eerst bij REPO_URL jouw GitHub link in!
    pause
    exit /b 1
)

echo =================================================================
echo   GitHub Update ^& Release Pusher
echo   Map: %CD%
echo =================================================================

:: 1. Voorkom dat een verborgen .git in 'Releases' de Python scripts blokkeert
if exist "Releases\.git" (
    echo [INFO] Verborgen .git map gevonden in Releases - wordt opgeruimd...
    rmdir /s /q "Releases\.git"
    git rm --cached Releases >nul 2>&1
)

:: 2. Initialiseer Git als dat nog niet is gebeurd
if not exist ".git" (
    echo [INFO] Git repository initialiseren...
    git init
    git branch -M main
    git remote add origin "%REPO_URL%"
) else (
    git remote set-url origin "%REPO_URL%"
)

:: 3. Vraag om een korte omschrijving van de wijziging
set /p COMMIT_MSG="Wat heb je gewijzigd? (Enter = 'Update release'): "
if "%COMMIT_MSG%"=="" set COMMIT_MSG=Update release

:: 3A. Build de .exe bestanden met build_exes.bat
call build_exes.bat

:: 4. Alles toevoegen, committen en pushen naar GitHub
echo.
echo [INFO] Bestanden klaarzetten en uploaden naar GitHub...
git add .
git commit -m "%COMMIT_MSG%"
git branch -M main
git push -f -u origin main

if %errorlevel% neq 0 (
    echo.
    echo [FOUT] Het pushen naar GitHub is mislukt. Controleer de URL of je login.
) else (
    echo.
    echo =================================================================
    echo   SUCCES! Wijzigingen staan op GitHub.
    echo   GitHub Actions bouwt nu automatisch de nieuwe .exe release.
    echo =================================================================
)

pause
