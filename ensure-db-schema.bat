@echo off
setlocal
title Cinema System - Check Database Schema

set "PROJECT_ROOT=%~dp0"
set "MYSQL_EXE=D:\MySQL\MySQL Server 8.0\bin\mysql.exe"

if not exist "%MYSQL_EXE%" (
  echo [ERROR] mysql.exe was not found: %MYSQL_EXE%
  exit /b 1
)

rem The reservation table is part of the atomic seat-lock migration.
set "SEAT_TABLE_EXISTS=0"
set "CHECK_FILE=%TEMP%\cinema-schema-check-%RANDOM%.txt"
"%MYSQL_EXE%" -uroot --batch --skip-column-names -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='DB' AND table_name='seat_reservation'" > "%CHECK_FILE%"
if not errorlevel 1 set /p "SEAT_TABLE_EXISTS=" < "%CHECK_FILE%"
del /q "%CHECK_FILE%" >nul 2>&1

if not "%SEAT_TABLE_EXISTS%"=="1" (
  echo       Applying seat reservation table migration...
  "%MYSQL_EXE%" -uroot --default-character-set=utf8mb4 < "%PROJECT_ROOT%sql\add_seat_reservation_20260926.sql"
  if errorlevel 1 (
    echo       [ERROR] Seat reservation migration failed.
    exit /b 1
  )
  echo       Seat reservation table is ready.
)

rem Business orchestration now lives in Java @Transactional services. Remove
rem legacy triggers/procedures so payment and sales-summary updates are not run twice.
echo       Removing legacy database triggers and procedures...
"%MYSQL_EXE%" -uroot --default-character-set=utf8mb4 < "%PROJECT_ROOT%sql\remove_db_business_routines_20260929.sql"
if errorlevel 1 (
    echo       [ERROR] Legacy database routine cleanup failed.
    exit /b 1
  )
echo       Applying concert booking increment...
"%MYSQL_EXE%" -uroot --default-character-set=utf8mb4 < "%PROJECT_ROOT%sql\concert_increment.sql"
if errorlevel 1 (
    echo       [ERROR] Concert migration failed.
    exit /b 1
)

echo       Java transaction services are ready.

exit /b 0
