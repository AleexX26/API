@echo off
setlocal EnableExtensions
rem ============================================================
rem  Instala TODO lo necesario en un PC nuevo: Git, Python 3.12, el codigo
rem  del comparador, el entorno de Python con sus dependencias, Playwright y
rem  Chromium y, si hay un ZIP de datos, los datos.
rem
rem  Copia SOLO este archivo (y el ZIP de datos si lo tienes) al PC nuevo y haz
rem  doble clic. Hace falta Windows 10/11 con internet.
rem
rem  Direccion del repositorio, por este orden:
rem    1) como argumento:  instalar_todo.bat https://...
rem    2) en un archivo repositorio.txt junto a este archivo (una sola linea)
rem    3) si no, la pregunta al ejecutarlo.
rem  ZIP de datos que reconoce (junto a este archivo o en Descargas):
rem    API-para-otro-pc.zip (opcion 6 de Herramientas.cmd; se usa solo su carpeta data)
rem    API-datos.zip        (solo datos)
rem ============================================================
title Instalar comparador de imprentas
set "REPO=%~1"
set "DEST=%USERPROFILE%\Desktop\Proyectos\API"
set "AQUI=%~dp0"
if not defined REPO if exist "%AQUI%repositorio.txt" set /p REPO=<"%AQUI%repositorio.txt"

echo.
echo === 1/6 Comprobando winget ===
where winget >nul 2>nul
if errorlevel 1 (
  echo No se encuentra winget. Abre la Microsoft Store, actualiza "Instalador de aplicacion" y vuelve a ejecutar este archivo.
  pause & exit /b 1
)

echo.
echo === 2/6 Git ===
where git >nul 2>nul
if errorlevel 1 (
  winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
) else (
  echo Git ya esta instalado.
)
set "PATH=%PATH%;C:\Program Files\Git\cmd"

echo.
echo === 3/6 Python 3.12 ===
python --version >nul 2>nul
if errorlevel 1 (
  winget install --id Python.Python.3.12 -e --silent --accept-package-agreements --accept-source-agreements
) else (
  echo Python ya esta instalado.
)
rem el alias de la Microsoft Store (python.exe vacio) puede ir antes en el PATH: ponemos la carpeta real la primera
set "PATH=%LOCALAPPDATA%\Programs\Python\Python312;%LOCALAPPDATA%\Programs\Python\Python312\Scripts;%PATH%"

echo.
echo === 4/6 Codigo del comparador ===
where git >nul 2>nul
if errorlevel 1 (
  echo Git no se ha podido instalar. Cierra esta ventana, abre otra y ejecuta este archivo de nuevo.
  pause & exit /b 1
)
if exist "%DEST%\.git" goto actualizar
if defined REPO goto clonar
echo No se ha indicado la direccion del repositorio.
set /p REPO=Pega la direccion del repositorio (https://...) y pulsa Enter:
if not defined REPO (
  echo Sin direccion no puedo descargar el codigo. Vuelve a ejecutar este archivo.
  pause & exit /b 1
)
:clonar
if not exist "%USERPROFILE%\Desktop\Proyectos" mkdir "%USERPROFILE%\Desktop\Proyectos"
echo Descargando el codigo. Si el repositorio es privado, se abrira el navegador para iniciar sesion.
git clone "%REPO%" "%DEST%"
goto comprobarcodigo
:actualizar
echo Ya existe %DEST%: se actualiza con git pull.
git -C "%DEST%" pull
:comprobarcodigo
if not exist "%DEST%\app" (
  echo No se ha descargado el codigo. Revisa la direccion y la sesion de GitHub, y vuelve a ejecutar este archivo.
  pause & exit /b 1
)

echo.
echo === 5/6 Datos ===
set "ZIP="
for %%N in (API-para-otro-pc.zip API-datos.zip) do (
  if not defined ZIP if exist "%AQUI%%%N" set "ZIP=%AQUI%%%N"
  if not defined ZIP if exist "%USERPROFILE%\Downloads\%%N" set "ZIP=%USERPROFILE%\Downloads\%%N"
)
if not defined ZIP goto sinzip
for %%F in ("%ZIP%") do set "ZNAME=%%~nxF"
if not exist "%DEST%\data\catalog.sqlite3" goto ponerdatos
echo AVISO: este PC ya tiene una base de datos. Si sigues, se SUSTITUYE por la del ZIP.
choice /c SN /n /m "Sustituir los datos por los del ZIP? (S/N) "
if errorlevel 2 goto omitirdatos
:ponerdatos
echo Descomprimiendo %ZIP% ...
if /i "%ZNAME%"=="API-para-otro-pc.zip" goto datoscompleto
powershell -NoProfile -Command "Expand-Archive -LiteralPath '%ZIP%' -DestinationPath '%DEST%\data' -Force"
goto entorno
:datoscompleto
rem el ZIP completo trae el proyecto entero: solo se toma su carpeta data (el codigo ya viene de Git)
powershell -NoProfile -Command "$t = Join-Path $env:TEMP 'API-zip-datos'; if (Test-Path $t) { Remove-Item $t -Recurse -Force }; Expand-Archive -LiteralPath '%ZIP%' -DestinationPath $t -Force; $d = Join-Path $t 'API\data'; if (-not (Test-Path $d)) { Write-Host 'El ZIP no trae la carpeta data.'; exit 1 }; New-Item -ItemType Directory -Force '%DEST%\data' | Out-Null; Copy-Item (Join-Path $d '*') '%DEST%\data' -Recurse -Force; Remove-Item $t -Recurse -Force"
if errorlevel 1 echo No se han podido copiar los datos del ZIP.
goto entorno
:sinzip
echo No he encontrado un ZIP de datos (API-para-otro-pc.zip o API-datos.zip, junto a este archivo ni en Descargas). Se instala sin datos.
goto entorno
:omitirdatos
echo Se mantienen los datos que ya habia en este PC.

:entorno
echo.
echo === 6/6 Entorno de Python, Playwright y Chromium ===
if exist "%DEST%\herramientas\Herramientas.cmd" (
  call "%DEST%\herramientas\Herramientas.cmd" preparar
  if errorlevel 1 (
    echo.
    echo La preparacion del entorno ha fallado. Lee el error de arriba y vuelve a ejecutar este archivo.
    pause & exit /b 1
  )
)
rem las claves no viajan en Git ni en el ZIP: se crea el .env desde la plantilla y se rellena a mano
if not exist "%DEST%\.env" if exist "%DEST%\.env.example" (
  copy "%DEST%\.env.example" "%DEST%\.env" >nul
  echo Creado %DEST%\.env desde la plantilla. Abrelo y pon ahi las claves reales ^(WooCommerce, etc.^).
)

echo.
echo ============================================================
echo  LISTO. Carpeta: %DEST%
echo  - Abrir el comparador:       Abrir comparador.cmd
echo  - Compartirlo en la oficina: Abrir comparador para la oficina.cmd
echo  - Recoger datos, importar el Excel, empaquetar:  herramientas\Herramientas.cmd
echo    ^(la recogida se hace en UN solo PC a la vez^)
echo  - Las claves van en el archivo .env de esta carpeta ^(no se sube a Git^).
echo ============================================================
pause
endlocal
