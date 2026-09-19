@echo off
setlocal EnableExtensions

title Object Builder - Rebuild

rem Apache Flex/AIR (mxmlc) nao funciona no JDK 21+. Use JDK 17.
set "JAVA_HOME=C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"
set "SDK_PATH=C:\PokeTibiaProject\SDKs\apache-flex-4.16.1-air-51.2"
set "NODE_PATH=C:\PokeTibiaProject\SDKs\node-v20.18.1-win-x64"
set "ANT_PATH=C:\PokeTibiaProject\SDKs\apache-ant-1.10.14\bin"
set "CERT_PASSWORD=objectbuilder"

set "PATH=%JAVA_HOME%\bin;%NODE_PATH%;%ANT_PATH%;%PATH%"

cd /d "%~dp0"

echo.
echo ========================================
echo   Object Builder - Rebuild (Release)
echo ========================================
echo.

if not exist "%JAVA_HOME%\bin\java.exe" (
    echo [ERRO] JDK nao encontrado em:
    echo %JAVA_HOME%
    echo.
    pause
    exit /b 1
)

if not exist "%SDK_PATH%\bin\adt.bat" (
    echo [ERRO] SDK nao encontrado em:
    echo %SDK_PATH%
    echo.
    pause
    exit /b 1
)

if not exist "%NODE_PATH%\node.exe" (
    echo [ERRO] Node.js nao encontrado em:
    echo %NODE_PATH%
    echo.
    pause
    exit /b 1
)

where asconfigc >nul 2>&1
if errorlevel 1 (
    echo [ERRO] asconfigc nao encontrado no PATH.
    echo Instale com: npm install -g asconfigc
    echo.
    pause
    exit /b 1
)

if not exist "object_builder.p12" (
    echo Certificado object_builder.p12 nao encontrado. Gerando self-signed...
    call "%SDK_PATH%\bin\adt.bat" -certificate -cn ObjectBuilder -o PokeMyth -c BR 2048-RSA object_builder.p12 %CERT_PASSWORD%
    if errorlevel 1 (
        echo [ERRO] Falha ao gerar object_builder.p12
        echo.
        pause
        exit /b 1
    )
    echo   object_builder.p12 gerado.
    echo.
)

echo Encerrando ObjectBuilder.exe (se estiver em execucao)...
taskkill /F /IM ObjectBuilder.exe >nul 2>&1
if errorlevel 1 (
    echo   Nenhum processo ObjectBuilder.exe em execucao.
) else (
    echo   ObjectBuilder.exe encerrado.
    ping -n 2 127.0.0.1 >nul
)
echo.

echo Compilando...
echo.

call "%NODE_PATH%\asconfigc.cmd" --sdk "%SDK_PATH%" --debug=false --air bundle --storepass %CERT_PASSWORD% --jvmargs="-Xmx2048m"
set "BUILD_EXIT=%ERRORLEVEL%"

echo.

if %BUILD_EXIT% neq 0 (
    echo ========================================
    echo   BUILD FALHOU (codigo %BUILD_EXIT%)
    echo ========================================
    echo.
    pause
    exit /b %BUILD_EXIT%
)

echo ========================================
echo   BUILD CONCLUIDO COM SUCESSO
echo ========================================
echo.
echo Saida: %~dp0bin\ObjectBuilder.exe
echo.

endlocal
exit /b 0
