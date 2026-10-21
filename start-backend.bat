@echo off
setlocal
title Cinema System - Backend
set "PROJECT_ROOT=%~dp0"
set "JAVA_EXE=D:\jdk\jdk-21.0.5\bin\java.exe"

if defined JAVA_HOME if exist "%JAVA_HOME%\bin\java.exe" set "JAVA_EXE=%JAVA_HOME%\bin\java.exe"

if not exist "%JAVA_EXE%" (
  echo [ERROR] JDK 21 was not found.
  echo Expected: D:\jdk\jdk-21.0.5\bin\java.exe
  echo Or set JAVA_HOME to your JDK 21 directory.
  pause
  exit /b 1
)

"%JAVA_EXE%" -version 2>&1 | findstr /c:"21." >nul
if errorlevel 1 (
  echo [ERROR] Java is not JDK 21: %JAVA_EXE%
  "%JAVA_EXE%" -version
  pause
  exit /b 1
)

if not exist "%PROJECT_ROOT%backend\target\cinema-backend-1.0.0.jar" (
  echo [ERROR] Backend JAR was not found.
  echo Run Maven package first.
  pause
  exit /b 1
)

cd /d "%PROJECT_ROOT%backend"
echo Starting backend at http://localhost:8080 ...
"%JAVA_EXE%" -jar "target\cinema-backend-1.0.0.jar"
echo.
echo Backend exited with code %errorlevel%.
pause
