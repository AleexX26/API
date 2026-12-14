@echo off
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
  echo Falta el entorno de Python: este PC aun no esta preparado.
  choice /c SN /n /m "Prepararlo ahora? Instala todo, tarda unos minutos y necesita internet (S/N) "
  if errorlevel 2 exit /b 1
  call "herramientas\Herramientas.cmd" preparar
  if not exist ".venv\Scripts\python.exe" ( pause & exit /b 1 )
)
".venv\Scripts\python.exe" web_server.py --open
pause
