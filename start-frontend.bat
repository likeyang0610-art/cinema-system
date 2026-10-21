@echo off
setlocal
title Cinema System - Frontend
set "PROJECT_ROOT=%~dp0"
set "NODE_CMD=node.exe"

rem Prefer the Node runtime bundled with Codex. Its npm command is a Corepack
rem shim and may download npm on the first run, so Vite is started directly
rem with node below. This keeps one-click startup independent of npm bootstrap.
for /d %%D in ("%LOCALAPPDATA%\OpenAI\Codex\runtimes\cua_node\*") do (
  if exist "%%~fD\bin\node.exe" (
    set "NODE_CMD=%%~fD\bin\node.exe"
  )
)

if "%NODE_CMD%"=="node.exe" (
  where node.exe >nul 2>&1
  if errorlevel 1 (
    echo [ERROR] Node.js was not found. Install Node.js or check the Codex runtime.
    pause
    exit /b 1
  )
)

if not exist "%PROJECT_ROOT%frontend\package.json" (
  echo [ERROR] frontend\package.json was not found.
  pause
  exit /b 1
)

if not exist "%PROJECT_ROOT%frontend\node_modules\vite\bin\vite.js" (
  echo [ERROR] Vite was not found. Run npm install in the frontend directory first.
  pause
  exit /b 1
)

cd /d "%PROJECT_ROOT%frontend"
echo Starting frontend at http://localhost:5173 ...
"%NODE_CMD%" "%PROJECT_ROOT%frontend\node_modules\vite\bin\vite.js" --host 0.0.0.0 --port 5173
echo.
echo Frontend exited with code %errorlevel%.
pause
