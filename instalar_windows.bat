@echo off
setlocal EnableDelayedExpansion

echo.
echo  =========================================
echo    AUDIO CONVERTER - Instalador
echo  =========================================
echo.

python --version >nul 2>&1
if errorlevel 1 (
    echo  [ERRO] Python nao encontrado.
    echo.
    echo  Instale em: https://www.python.org/downloads/
    echo  Marque "Add Python to PATH" durante a instalacao.
    echo.
    pause
    exit /b 1
)
for /f "tokens=*" %%i in ('python --version 2^>^&1') do set PYVER=%%i
echo  [OK] !PYVER!

set INSTALL_DIR=%USERPROFILE%\AudioConverter
set FFMPEG_DIR=%INSTALL_DIR%\ffmpeg

if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%"
if not exist "%FFMPEG_DIR%"  mkdir "%FFMPEG_DIR%"

echo  [..] Copiando conv.py...
copy /Y "%~dp0conv.py" "%INSTALL_DIR%\conv.py" >nul
if errorlevel 1 (
    echo  [ERRO] Falha ao copiar conv.py. O arquivo esta na mesma pasta?
    pause
    exit /b 1
)

echo  [..] Criando comando conv para CMD...
(
    echo @echo off
    echo python "%INSTALL_DIR%\conv.py" %%*
) > "%INSTALL_DIR%\conv.bat"
echo  [OK] conv.bat criado.

echo  [..] Instalando yt-dlp...
python -m pip install yt-dlp --quiet --upgrade
echo  [OK] yt-dlp OK.

ffmpeg -version >nul 2>&1
if not errorlevel 1 (
    echo  [OK] ffmpeg ja instalado.
    set EXTRA_PATH=
    goto ffmpeg_done
)

if exist "%FFMPEG_DIR%\bin\ffmpeg.exe" (
    echo  [OK] ffmpeg ja instalado localmente.
    set EXTRA_PATH=%FFMPEG_DIR%\bin
    goto ffmpeg_done
)

echo  [..] Baixando ffmpeg (1-2 minutos)...
set FFMPEG_ZIP=%TEMP%\ffmpeg_setup.zip
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri 'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip' -OutFile '%FFMPEG_ZIP%' -UseBasicParsing"

if not exist "%FFMPEG_ZIP%" (
    echo  [AVISO] Falha no download do ffmpeg. MP3 funciona, WAV nao disponivel.
    set EXTRA_PATH=
    goto ffmpeg_done
)

echo  [..] Extraindo ffmpeg...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%FFMPEG_ZIP%' -DestinationPath '%FFMPEG_DIR%' -Force"
del /q "%FFMPEG_ZIP%" 2>nul

set FFMPEG_EXTRACTED=
for /d %%D in ("%FFMPEG_DIR%\ffmpeg-*") do set FFMPEG_EXTRACTED=%%D

if not defined FFMPEG_EXTRACTED (
    echo  [AVISO] Extracao falhou.
    set EXTRA_PATH=
    goto ffmpeg_done
)

if not exist "%FFMPEG_DIR%\bin" mkdir "%FFMPEG_DIR%\bin"
copy /Y "!FFMPEG_EXTRACTED!\bin\ffmpeg.exe"  "%FFMPEG_DIR%\bin\ffmpeg.exe"  >nul
copy /Y "!FFMPEG_EXTRACTED!\bin\ffprobe.exe" "%FFMPEG_DIR%\bin\ffprobe.exe" >nul
rd /s /q "!FFMPEG_EXTRACTED!"
echo  [OK] ffmpeg instalado.
set EXTRA_PATH=%FFMPEG_DIR%\bin

:ffmpeg_done

echo  [..] Atualizando PATH...
for /f "tokens=2*" %%A in ('reg query "HKCU\Environment" /v PATH 2^>nul') do set CURRENT_PATH=%%B
if not defined CURRENT_PATH set CURRENT_PATH=

set NEW_PATH=!CURRENT_PATH!

echo !NEW_PATH! | findstr /I /C:"%INSTALL_DIR%" >nul
if errorlevel 1 (
    if "!NEW_PATH!"=="" (
        set NEW_PATH=%INSTALL_DIR%
    ) else (
        set NEW_PATH=!NEW_PATH!;%INSTALL_DIR%
    )
)

if defined EXTRA_PATH (
    echo !NEW_PATH! | findstr /I /C:"%EXTRA_PATH%" >nul
    if errorlevel 1 set NEW_PATH=!NEW_PATH!;%EXTRA_PATH%
)

setx PATH "!NEW_PATH!" >nul
echo  [OK] PATH atualizado.

echo  [..] Configurando alias no PowerShell...
set PS_PROFILE=%USERPROFILE%\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1
if not exist "%USERPROFILE%\Documents\WindowsPowerShell" mkdir "%USERPROFILE%\Documents\WindowsPowerShell"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force" >nul 2>&1

findstr /C:"AudioConverter" "%PS_PROFILE%" >nul 2>&1
if errorlevel 1 (
    echo. >> "%PS_PROFILE%"
    echo # Audio Converter >> "%PS_PROFILE%"
    echo function conv { python "%INSTALL_DIR%\conv.py" $args } >> "%PS_PROFILE%"
    echo  [OK] Alias conv adicionado ao PowerShell.
) else (
    echo  [OK] Alias conv ja existe.
)

echo.
echo  =========================================
echo    Instalacao concluida!
echo  =========================================
echo.
echo  Feche e reabra o CMD ou PowerShell.
echo.
echo  Uso:
echo    conv https://youtube.com/watch?v=...
echo    conv https://open.spotify.com/track/...
echo    conv https://soundcloud.com/artista/musica
echo.
pause
