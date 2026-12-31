@echo off
rem Compile jsNote.js et ServiceWorker.js
setlocal
cd /d "%~dp0"
if "%PAS2JS%"=="" set PAS2JS=C:\lazarus\pas2js-win64-x86_64-3.0.1\bin\pas2js.exe
set OPTIONS=-Jeutf-8 -Jirtl.js -Jc -Jminclude -O1 -vewn "-Fu%CD%\..\..\jsFrequences" "-FE%CD%"
"%PAS2JS%" -Tbrowser %OPTIONS% "%CD%\jsNote.lpr" || exit /b 1
"%PAS2JS%" -Tnodejs %OPTIONS% "%CD%\ServiceWorker.lpr" || exit /b 1
