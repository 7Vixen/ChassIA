@echo off
chcp 65001 >nul
setlocal EnableExtensions
title ChassIA - Lanceur

rem ===========================================================================
rem  ChassIA - Lanceur de developpement (Windows)
rem
rem  1/4  Verifie les prerequis (Flutter, adb, venv Python, modele ONNX)
rem  2/4  Detecte le telephone Android branche en USB et cree le pont adb reverse
rem  3/4  Demarre le backend FastAPI et attend qu'il reponde
rem  4/4  Lance l'application Flutter sur le telephone
rem
rem  Usage : double-cliquer sur ce fichier, ou taper : lancer_chassia.bat
rem ===========================================================================

set "ROOT=%~dp0"
set "BACKEND_DIR=%ROOT%backend"
set "VENV_PY=%BACKEND_DIR%\.venv\Scripts\python.exe"
set "MODEL_FILE=%BACKEND_DIR%\model\model.onnx"
set "PORT=8000"
set "HEALTH_URL=http://127.0.0.1:%PORT%/health"
set "ADB_OUT=%TEMP%\chassia_adb_devices.txt"
set "PHONE_OUT=%TEMP%\chassia_phone_model.txt"
set "HEALTH_OUT=%TEMP%\chassia_health.json"

cls
echo.
echo   ============================================================
echo      ChassIA - Photographie. Découvre. Gagne.
echo      Lanceur de développement : backend + application Android
echo   ============================================================

rem ---------------------------------------------------------------------------
rem  Etape 1/4 : prerequis
rem ---------------------------------------------------------------------------
echo.
echo   ------------------------------------------------------------
echo    Étape 1/4 - Vérification des prérequis
echo   ------------------------------------------------------------
echo.

set "FLUTTER="
for /f "delims=" %%i in ('where flutter 2^>nul') do if not defined FLUTTER set "FLUTTER=%%i"
if not defined FLUTTER (
    echo   [ERREUR] Flutter est introuvable dans le PATH.
    echo            Installez Flutter 3.47.7, voir la section 7 du README.
    echo.
    pause
    exit /b 1
)
echo   [OK] Flutter      : %FLUTTER%

rem JDK 17 requis par Gradle : si JAVA_HOME n'est pas défini dans cette
rem session (terminal ouvert avant l'installation), on le détecte ici.
set "JAVA_OK="
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\java.exe" set "JAVA_OK=1"
if not defined JAVA_OK (
    for /d %%d in ("C:\Program Files\Eclipse Adoptium\jdk-17*") do (
        if not defined JAVA_OK (
            set "JAVA_HOME=%%~d"
            set "JAVA_OK=1"
        )
    )
)
if not defined JAVA_OK (
    for /d %%d in ("C:\Program Files\Java\jdk-17*") do (
        if not defined JAVA_OK (
            set "JAVA_HOME=%%~d"
            set "JAVA_OK=1"
        )
    )
)
if not defined JAVA_OK (
    echo   [ERREUR] JDK 17 introuvable ^(JAVA_HOME non défini^).
    echo            Installez Eclipse Temurin 17 :
    echo              winget install --id EclipseAdoptium.Temurin.17.JDK -e
    echo.
    pause
    exit /b 1
)
set "PATH=%JAVA_HOME%\bin;%PATH%"
echo   [OK] JDK 17       : %JAVA_HOME%

set "ADB="
if defined ANDROID_HOME if exist "%ANDROID_HOME%\platform-tools\adb.exe" set "ADB=%ANDROID_HOME%\platform-tools\adb.exe"
if not defined ADB if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
if not defined ADB if exist "C:\Android\sdk\platform-tools\adb.exe" set "ADB=C:\Android\sdk\platform-tools\adb.exe"
if not defined ADB for /f "delims=" %%i in ('where adb 2^>nul') do if not defined ADB set "ADB=%%i"
if not defined ADB (
    echo   [ERREUR] adb est introuvable : installez les Android SDK Platform-Tools.
    echo            Attendu dans %%ANDROID_HOME%%\platform-tools\adb.exe
    echo.
    pause
    exit /b 1
)
echo   [OK] adb          : %ADB%

if not exist "%VENV_PY%" (
    echo   [ERREUR] Environnement Python du backend introuvable :
    echo            %VENV_PY%
    echo            À créer une fois depuis backend\ :
    echo              py -3.11 -m venv .venv
    echo              .venv\Scripts\python.exe -m pip install -r requirements.txt -r requirements-dev.txt
    echo.
    pause
    exit /b 1
)
echo   [OK] Python       : backend\.venv

if not exist "%MODEL_FILE%" (
    echo   [ERREUR] Modèle IA absent : %MODEL_FILE%
    echo            Téléchargez-le une fois depuis la racine :
    echo              py -3.11 backend\scripts\download_model.py
    echo.
    pause
    exit /b 1
)
echo   [OK] Modèle IA    : backend\model\model.onnx

rem ---------------------------------------------------------------------------
rem  Etape 2/4 : telephone Android
rem ---------------------------------------------------------------------------
echo.
echo   ------------------------------------------------------------
echo    Étape 2/4 - Téléphone Android en USB
echo   ------------------------------------------------------------
echo.

"%ADB%" start-server >nul 2>&1

:detect_phone
set "SERIAL="
set "DEVICE_COUNT=0"
set "UNAUTHORIZED=0"
set "OTHER_STATE="
"%ADB%" devices > "%ADB_OUT%" 2>nul
for /f "usebackq skip=1 tokens=1,2" %%a in ("%ADB_OUT%") do (
    if /i "%%b"=="device" (
        set /a DEVICE_COUNT+=1
        if not defined SERIAL set "SERIAL=%%a"
    ) else if /i "%%b"=="unauthorized" (
        set "UNAUTHORIZED=1"
    ) else if not "%%b"=="" (
        set "OTHER_STATE=%%b"
    )
)

if defined SERIAL goto :phone_ready

echo   [!] Aucun téléphone prêt à recevoir l'application.
if "%UNAUTHORIZED%"=="1" (
    echo       Un téléphone est branché mais NON AUTORISÉ.
    echo       Sur le téléphone : acceptez "Autoriser le débogage USB"
    echo       et cochez "Toujours autoriser depuis cet ordinateur".
) else if defined OTHER_STATE (
    echo       Un appareil est détecté mais son état est : %OTHER_STATE%
    echo       Débranchez-le puis rebranchez-le, et vérifiez qu'il est déverrouillé.
) else (
    echo       Aucun appareil détecté. Vérifiez :
    echo         - le câble USB est branché ^(câble de données, pas de charge seule^)
    echo         - le téléphone est déverrouillé
    echo         - Options de développeur ^> Débogage USB activé
)
echo.
choice /c ON /n /m "   Réessayer la détection ? [O] Oui  [N] Quitter : "
if errorlevel 2 (
    echo.
    echo   Lancement annulé.
    echo.
    pause
    exit /b 1
)
echo.
goto :detect_phone

:phone_ready
del /q "%ADB_OUT%" >nul 2>&1
set "PHONE_MODEL="
"%ADB%" -s %SERIAL% shell getprop ro.product.model > "%PHONE_OUT%" 2>nul
for /f "usebackq delims=" %%m in ("%PHONE_OUT%") do if not defined PHONE_MODEL set "PHONE_MODEL=%%m"
if not defined PHONE_MODEL set "PHONE_MODEL=Téléphone Android"
del /q "%PHONE_OUT%" >nul 2>&1

echo   [OK] Téléphone    : %PHONE_MODEL% (%SERIAL%)
if %DEVICE_COUNT% GTR 1 echo   [i]  Plusieurs appareils connectés : le premier listé est utilisé.

"%ADB%" -s %SERIAL% reverse tcp:%PORT% tcp:%PORT% >nul 2>&1
if errorlevel 1 (
    echo   [ERREUR] Impossible de créer le pont USB vers le port %PORT%.
    echo            Débranchez puis rebranchez le téléphone et relancez ce script.
    echo.
    pause
    exit /b 1
)
echo   [OK] Pont USB     : port %PORT% du téléphone redirigé vers le PC

rem ---------------------------------------------------------------------------
rem  Etape 3/4 : backend
rem ---------------------------------------------------------------------------
echo.
echo   ------------------------------------------------------------
echo    Étape 3/4 - Backend FastAPI
echo   ------------------------------------------------------------
echo.

curl.exe -s -f --max-time 2 "%HEALTH_URL%" > "%HEALTH_OUT%" 2>nul
if not errorlevel 1 (
    findstr /r /c:"model_loaded.:true" "%HEALTH_OUT%" >nul 2>&1
    if not errorlevel 1 (
        echo   [OK] Backend      : déjà actif sur le port %PORT%, réutilisé
        del /q "%HEALTH_OUT%" >nul 2>&1
        goto :step4
    )
)

set "PORT_PID="
for /f "tokens=5" %%p in ('netstat -ano ^| findstr /r /c:":%PORT% .*LISTENING" 2^>nul') do if not defined PORT_PID set "PORT_PID=%%p"
if defined PORT_PID (
    echo   [ERREUR] Le port %PORT% est occupé par un autre programme ^(PID %PORT_PID%^).
    echo            Libérez-le avec : taskkill /PID %PORT_PID% /F
    echo            ou arrêtez le programme concerné, puis relancez ce script.
    echo.
    pause
    exit /b 1
)

echo   Démarrage du backend dans la fenêtre "ChassIA - Backend"...
start "ChassIA - Backend" /D "%BACKEND_DIR%" cmd /k ".venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port %PORT%"
echo   Chargement du modèle MobileNetV2
<nul set /p "="

set /a TRY=0
:wait_backend
set /a TRY+=1
curl.exe -s -f --max-time 2 "%HEALTH_URL%" > "%HEALTH_OUT%" 2>nul
if not errorlevel 1 (
    findstr /r /c:"model_loaded.:true" "%HEALTH_OUT%" >nul 2>&1
    if not errorlevel 1 goto :backend_ready
)
if %TRY% GEQ 60 goto :backend_timeout
<nul set /p "=."
timeout /t 1 /nobreak >nul 2>&1
goto :wait_backend

:backend_timeout
echo.
echo.
echo   [ERREUR] Le backend n'a pas répondu après 60 secondes.
echo            Consultez la fenêtre "ChassIA - Backend" pour voir l'erreur.
echo            Causes fréquentes : port %PORT% occupé, dépendance manquante.
echo.
pause
exit /b 1

:backend_ready
echo.
del /q "%HEALTH_OUT%" >nul 2>&1
echo   [OK] Backend      : prêt sur http://127.0.0.1:%PORT% (modèle chargé)

rem ---------------------------------------------------------------------------
rem  Etape 4/4 : application Flutter
rem ---------------------------------------------------------------------------
:step4
echo.
echo   ------------------------------------------------------------
echo    Étape 4/4 - Application Flutter sur le téléphone
echo   ------------------------------------------------------------
echo.
echo   Appareil : %PHONE_MODEL%
echo   API      : http://127.0.0.1:%PORT%  (pont USB adb reverse)
echo.
echo   Premier lancement : compilation et installation de l'APK, 1 à 3 minutes.
echo   Dans Flutter : r = rechargement à chaud, q = quitter.
echo.

cd /d "%ROOT%"
call flutter run -d %SERIAL% --dart-define=API_BASE_URL=http://127.0.0.1:%PORT%
if errorlevel 1 (
    echo.
    echo   [ERREUR] flutter run a échoué. Lisez le message ci-dessus.
    echo            Le backend reste disponible dans la fenêtre "ChassIA - Backend".
    echo.
    pause
    exit /b 1
)

echo.
echo   Application fermée.
echo   Le backend n'est pas arrêté automatiquement : fermez sa fenêtre
echo   "ChassIA - Backend" pour l'arrêter.
echo.
pause
exit /b 0
