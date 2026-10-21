@echo off
setlocal
title Cinema System - Start All
cd /d "%~dp0"

echo ==========================================
echo   Cinema System - Start All Services
echo ==========================================
echo.

echo [1/4] Checking MySQL on port 3306...
call :port_open 3306
if not errorlevel 1 (
  echo       MySQL is already running.
) else (
  if not exist "D:\MySQL\MySQL Server 8.0\bin\mysqld.exe" (
    echo       [ERROR] mysqld.exe was not found.
    goto :failed
  )
  echo       Starting MySQL...
  start "Cinema MySQL" /min "D:\MySQL\MySQL Server 8.0\bin\mysqld.exe" --defaults-file="D:\MySQL\MySQL Server 8.0\my.ini" --datadir="D:\MySQL\mysql-data-20248"
  call :wait_port 3306 20
  if errorlevel 1 (
    echo       [ERROR] MySQL did not open port 3306 within 20 seconds.
    goto :failed
  )
  echo       MySQL started successfully.
)

echo [2/4] Checking database schema and Java transaction rules...
call "%~dp0ensure-db-schema.bat"
if errorlevel 1 (
  echo       [ERROR] Database schema check failed.
  goto :failed
)

echo [3/4] Checking backend on port 8080...
call :port_open 8080
if not errorlevel 1 (
  echo       Backend is already running.
) else (
  echo       Starting backend...
  start "Cinema Backend" /min cmd /c start-backend.bat
  call :wait_port 8080 30
  if errorlevel 1 (
    echo       [ERROR] Backend did not open port 8080 within 30 seconds.
    echo       Check the minimized Cinema Backend window for details.
    goto :failed
  )
  echo       Backend started successfully.
)

echo [4/4] Checking frontend on port 5173...
call :port_open 5173
if not errorlevel 1 (
  echo       Frontend is already running.
) else (
  echo       Starting frontend...
  start "Cinema Frontend" /min cmd /c start-frontend.bat
  call :wait_port 5173 60
  if errorlevel 1 (
    echo       [ERROR] Frontend did not open port 5173 within 60 seconds.
    echo       Check the minimized Cinema Frontend window for details.
    goto :failed
  )
  echo       Frontend started successfully.
)

echo.
echo ==========================================
echo   All services are ready.
echo   Open: http://localhost:5173
echo   Demo account: u001 / 123456
echo ==========================================
echo.
pause
exit /b 0

:port_open
powershell.exe -NoProfile -Command "if (Get-NetTCPConnection -State Listen -LocalPort %1 -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"
exit /b %errorlevel%

:wait_port
powershell.exe -NoProfile -Command "$deadline=(Get-Date).AddSeconds(%2); do { if(Get-NetTCPConnection -State Listen -LocalPort %1 -ErrorAction SilentlyContinue){exit 0}; Start-Sleep -Milliseconds 500 } while((Get-Date)-lt $deadline); exit 1"
exit /b %errorlevel%

:failed
echo.
echo Startup was not completed. Keep this window open and read the error above.
pause
exit /b 1
