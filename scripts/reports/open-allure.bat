@echo off
setlocal
set "PRODUCT=%~1"
if "%PRODUCT%"=="" set "PRODUCT=capital"
set "ROOT=%~dp0..\.."
cd /d "%ROOT%"

call "%~dp0..\_lib\resolve-java-maven.bat"
if errorlevel 1 exit /b 1

dir /b /ad ".allure\allure-*" >nul 2>&1
if errorlevel 1 (
  echo Installing Allure CLI to .allure ...
  if defined CLASSWORLDS_JAR (
    "%JAVA_HOME%\bin\java.exe" "-Dmaven.home=%M2_HOME%" "-Dmaven.multiModuleProjectDirectory=%CD%" -classpath "%CLASSWORLDS_JAR%" "-Dclassworlds.conf=%M2_HOME%\bin\m2.conf" org.codehaus.plexus.classworlds.launcher.Launcher -q io.qameta.allure:allure-maven:2.13.0:install
  ) else (
    mvn -q io.qameta.allure:allure-maven:2.13.0:install
  )
)

set "RESULTS=target\%PRODUCT%\allure-results"
set "REPORT=target\%PRODUCT%\allure-report"
if not exist "%RESULTS%" (
  echo No Allure results at %RESULTS%
  exit /b 1
)

set "ALLURE_BAT="
for /d %%A in (".allure\allure-*") do (
  set "ALLURE_BAT=%%A\bin\allure.bat"
)
if not defined ALLURE_BAT (
  echo Allure CLI was not installed. Results are still in %CD%\%RESULTS%
  exit /b 1
)

call "%ALLURE_BAT%" generate "%RESULTS%" -o "%REPORT%" --clean
if errorlevel 1 (
  echo Allure generate failed. Results are still in %CD%\%RESULTS%
  exit /b 1
)
echo Allure report generated.
rem JENKINS_HOME stays set because Jenkins is installed. Skip the browser only inside a Jenkins build.
if /i "%CI%"=="true" goto :generated
if defined BUILD_NUMBER goto :generated
if /i "%OPEN_ALLURE_BROWSER%"=="No" goto :generated

set "PORT=4811"
if /i "%PRODUCT%"=="money" set "PORT=4812"
if /i "%PRODUCT%"=="vyaapaar" set "PORT=4813"

rem HttpListener is owned by System in netstat, so stop the previous report server by its script.
powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*serve-allure.ps1*' -and $_.CommandLine -like '*-Port %PORT%*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

rem The html file stays on Loading in a browser. Serve it, then open that address.
start "Allure %PRODUCT%" /MIN powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve-allure.ps1" -Root "%CD%\%REPORT%" -Port %PORT%

powershell.exe -NoProfile -Command "$ok=$false; 1..40 | ForEach-Object { try { (New-Object Net.Sockets.TcpClient('127.0.0.1', %PORT%)).Close(); $ok=$true; break } catch { Start-Sleep -Milliseconds 250 } }; if (-not $ok) { exit 1 }"
if errorlevel 1 (
  echo Allure server did not start. Open http://127.0.0.1:%PORT%/ only after the server is running.
  echo Do not open %CD%\%REPORT%\index.html. That file stays on Loading.
  exit /b 1
)

start "" "http://127.0.0.1:%PORT%/"
echo Opened Allure: http://127.0.0.1:%PORT%/
exit /b 0

:generated
echo Allure HTML is ready. The browser was not opened.
exit /b 0
