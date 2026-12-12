@echo off
rem Build the github-runner-ubuntu image.
rem
rem Can be run from the repository root (or anywhere else - the script resolves
rem its own location): build.bat
rem Extra arguments are passed through to docker build, e.g.:
rem   build.bat --build-arg RUNNER_VERSION=2.339.0
setlocal

cd /d "%~dp0" || exit /b 1

set "IMAGE_NAME=github-runner-ubuntu"
set "CERT_PATH=%CD%\runner\intermediate.der"

rem The Dockerfile COPYs intermediate.der into the JDK trust store, so the
rem build context must contain it. It is gitignored (*.der) and provided
rem manually.
if not exist "runner\intermediate.der" (
    echo ERROR: intermediate.der not found.
    echo Place the intermediate certificate at:
    echo   %CERT_PATH%
    echo ^(the Dockerfile imports it into the JDK trust store, see runner\Dockerfile^)
    exit /b 1
)

where docker >nul 2>&1
if errorlevel 1 (
    echo ERROR: docker is not found in PATH. Install Docker Desktop and try again.
    exit /b 1
)

echo Building %IMAGE_NAME% ^(build context: runner\, certificate: %CERT_PATH%^)
pushd runner || exit /b 1
docker build -t %IMAGE_NAME% %*
set "BUILD_EXIT=%ERRORLEVEL%"
popd
if not "%BUILD_EXIT%"=="0" (
    echo ERROR: docker build failed.
    exit /b %BUILD_EXIT%
)

echo Build succeeded: %IMAGE_NAME%
endlocal
exit /b 0
