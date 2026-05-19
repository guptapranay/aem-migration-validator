@echo off
setlocal

set "DIR=%~dp0"
set "DIR=%DIR:~0,-1%"
cd /d "%DIR%"

set "PLAYWRIGHT_BROWSERS_PATH=%DIR%\ms-playwright"

echo Using runtime folder: "%DIR%"
echo Using Playwright browsers path: "%PLAYWRIGHT_BROWSERS_PATH%"

if not exist "%DIR%\aem-auth-login.exe" (
    echo Missing executable. Expected file: "%DIR%\aem-auth-login.exe" 1>&2
    exit /b 1
)

if not exist "%PLAYWRIGHT_BROWSERS_PATH%" (
    echo Missing Playwright browsers. Expected folder: "%PLAYWRIGHT_BROWSERS_PATH%" 1>&2
    exit /b 1
)

"%DIR%\aem-auth-login.exe" --input "%DIR%\..\customer\input\urls.xlsx" --config "%DIR%\..\customer\config\site-config.json" --side both %*

endlocal
