@echo off
setlocal
cd /d "%~dp0"
title DVOR 17 - Dedicated Server
echo ==== DVOR 17 / SERVER ====
echo 1. Co-op       / Yard
echo 2. Co-op       / School
echo 3. Deathmatch  / Yard
echo 4. Deathmatch  / School
choice /C 1234 /N /M "Select 1-4: "
set "pick=%errorlevel%"
set "mode=coop"
set "map=yard"
if %pick% GEQ 3 set "mode=dm"
if %pick%==2 set "map=school"
if %pick%==4 set "map=school"
set "port=27717"
if not defined DVOR_BIND set "DVOR_BIND=*"
echo UDP %port% - %mode% / %map%. Keep this window open.
if exist "Dvor17.exe" goto binary
if exist "..\win\Dvor17.exe" (
 cd ..\win
 goto binary
)
where godot >nul 2>&1 || goto missing
godot --headless --path ..\game --import
if errorlevel 1 goto missing
godot --headless --path ..\game -- --server --mode=%mode% --map=%map% --port=%port% --players=4 --limit=15 "--bind=%DVOR_BIND%"
goto done
:binary
if not exist "Dvor17.pck" goto missing
start "Dvor17" /b /wait "Dvor17.exe" --headless -- --server --mode=%mode% --map=%map% --port=%port% --players=4 --limit=15 "--bind=%DVOR_BIND%"
goto done
:missing
echo Missing Dvor17.exe + Dvor17.pck or Godot 4.8.
:done
echo Server stopped.
pause
