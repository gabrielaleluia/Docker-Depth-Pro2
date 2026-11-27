@echo off
rem Depth Pro 2 - launcher (Portugues / English)
rem Uso: arraste imagens/videos em cima deste arquivo, ou de dois cliques.
rem Usage: drag images/videos onto this file, or double-click it.
setlocal EnableExtensions
set "ROOT=%~dp0"
cd /d "%ROOT%"
title Depth Pro 2

rem ---------------------------------------------------------------
rem Idioma / Language
rem   Deixe vazio para detectar pelo Windows, ou use pt / en.
rem   Leave empty to detect from Windows, or set pt / en.
set "LANG_FORCE="
rem ---------------------------------------------------------------
call :set_language
call :ensure_docker || goto end
call :ensure_image || goto end

if "%~1"=="" goto pick_file

rem --- Arquivos arrastados sobre o .bat / Files dropped onto the .bat ---
call :reset_batch
set "VALID=0"
for %%F in (%*) do call :validate "%%~F"
if "%VALID%"=="0" goto after_menu
call :choose_model
for %%F in (%*) do if exist "input\%%~nxF" call :process "input\%%~nxF"
goto batch_done

rem --- Escolha por numero / Pick by number ---
:pick_file
call :reset_batch
echo.
echo %M_INPUT_LIST%
echo ------------------------
set "COUNT=0"
for /f "tokens=1,* delims=:" %%A in ('dir /b /a-d /on "input" 2^>nul ^| findstr /n "^"') do (
  echo   [%%A] %%B
  set "COUNT=%%A"
)
if "%COUNT%"=="0" echo   %M_EMPTY%
echo.
set "SEL="
set /p "SEL=%M_ASK_FILE% "
if not defined SEL goto pick_file
set "SEL=%SEL:"=%"
if "%SEL%"=="0" goto quit
echo %SEL%| findstr /r "^[0-9][0-9]*$" >nul || goto pick_path
set "NAME="
for /f "tokens=1,* delims=:" %%A in ('dir /b /a-d /on "input" 2^>nul ^| findstr /n "^"') do if "%%A"=="%SEL%" set "NAME=%%B"
if defined NAME goto pick_go
echo %M_INVALID%
goto pick_file
:pick_path
set "NAME=%SEL%"
:pick_go
call :validate "%NAME%" || goto pick_file
call :choose_model
call :process "input\%FNAME%"
goto batch_done

rem --- Fim do lote: continuar ou sair / End of batch: continue or quit ---
:batch_done
if %NFILES% lss 2 goto after_menu
call :fmt_gb %MAXTASKMB% G_MAX
echo.
echo %M_MAX_PEAK1% %NFILES% %M_MAX_PEAK2% %G_MAX% GB
:after_menu
echo.
echo %M_MENU%
choice /c %MENU_KEYS% /n /m "%M_MENU_ASK%"
if errorlevel 3 goto quit
if errorlevel 2 goto open_output
cls
goto pick_file
:open_output
start "" "%ROOT%output"
goto after_menu

:reset_batch
set "NFILES=0"
set "MAXTASKMB=0"
exit /b 0

rem ---------------------------------------------------------------
:set_language
set "UILANG=%LANG_FORCE%"
if defined UILANG goto lang_chosen
rem Idioma de exibicao do Windows / Windows display language
for /f "delims=" %%L in ('powershell -NoProfile -Command "(Get-UICulture).Name" 2^>nul') do set "UILANG=%%L"
if defined UILANG goto lang_chosen
rem Alternativa: formato regional / Fallback: regional format
for /f "tokens=3" %%L in ('reg query "HKCU\Control Panel\International" /v LocaleName 2^>nul ^| find "LocaleName"') do set "UILANG=%%L"
:lang_chosen
if /i "%UILANG:~0,2%"=="pt" goto lang_pt

rem --- English ---
set "YN=YN"
set "M_INPUT_LIST=Files in the input folder:"
set "M_ASK_FILE=File number (or drag a file into this window), 0 to quit:"
set "M_EMPTY=(empty - drag a file into this window)"
set "M_INVALID=[ERROR] Invalid number."
set "M_MENU=[C] Continue   [O] Open output folder   [Q] Quit"
set "M_MENU_ASK=Choose: "
set "MENU_KEYS=COQ"
set "M_MODEL=Model:"
set "M_MODEL_S=smallest and fastest"
set "M_MODEL_H=largest, ~3.5 GB, may run out of VRAM"
set "M_CHOOSE=Choose [1-4]: "
set "M_USING=Using"
set "M_NOT_FOUND=[ERROR] File not found:"
set "M_COPYING=Copying to the input folder:"
set "M_COPY_FAIL=[ERROR] Copy failed."
set "M_IS_VIDEO=is a video."
set "M_ASK_EXTRAS=Also save 16-bit PNG and NPZ for every frame (uses a lot of disk space)"
set "M_PROCESSING=Processing"
set "M_WITH=with"
set "M_FAILED=[ERROR] Processing failed for"
set "M_SEE_ABOVE=See the messages above."
set "M_NO_SMI=[warning] nvidia-smi not found: VRAM will not be measured."
set "M_VRAM_TASK=Peak VRAM of the task  :"
set "M_VRAM_GPU=Peak total GPU VRAM    :"
set "M_OF=of"
set "M_BEFORE=before the task:"
set "M_TIME=Time                   :"
set "M_MAX_PEAK1=Peak VRAM across the"
set "M_MAX_PEAK2=files:"
set "M_DOCKER_START=Docker Desktop is not running. Starting it..."
set "M_DOCKER_READY=Docker is ready."
set "M_DOCKER_FAIL=[ERROR] Docker did not respond within 3 minutes. Open Docker Desktop and try again."
set "M_BUILD=Image depthpro2:local not found. Building it (first time only)..."
set "M_BUILD_FAIL=[ERROR] Build failed."
set "DEC=."
exit /b 0

:lang_pt
set "YN=SN"
set "M_INPUT_LIST=Arquivos na pasta input:"
set "M_ASK_FILE=Numero do arquivo (ou arraste um arquivo para esta janela), 0 para sair:"
set "M_EMPTY=(vazia - arraste um arquivo para esta janela)"
set "M_INVALID=[ERRO] Numero invalido."
set "M_MENU=[C] Continuar   [A] Abrir pasta output   [S] Sair"
set "M_MENU_ASK=Escolha: "
set "MENU_KEYS=CAS"
set "M_MODEL=Modelo:"
set "M_MODEL_S=menor e mais rapido"
set "M_MODEL_H=maior, ~3.5 GB, pode faltar VRAM"
set "M_CHOOSE=Escolha [1-4]: "
set "M_USING=Usando"
set "M_NOT_FOUND=[ERRO] Arquivo nao encontrado:"
set "M_COPYING=Copiando para a pasta input:"
set "M_COPY_FAIL=[ERRO] Falha ao copiar."
set "M_IS_VIDEO=e um video."
set "M_ASK_EXTRAS=Salvar tambem PNG 16 bits e NPZ de cada frame (muito espaco em disco)"
set "M_PROCESSING=Processando"
set "M_WITH=com"
set "M_FAILED=[ERRO] O processamento falhou:"
set "M_SEE_ABOVE=Veja as mensagens acima."
set "M_NO_SMI=[aviso] nvidia-smi nao encontrado: sem medicao de VRAM."
set "M_VRAM_TASK=Pico de VRAM da tarefa :"
set "M_VRAM_GPU=Pico total da GPU      :"
set "M_OF=de"
set "M_BEFORE=antes da tarefa:"
set "M_TIME=Tempo                  :"
set "M_MAX_PEAK1=Pico de VRAM entre os"
set "M_MAX_PEAK2=arquivos:"
set "M_DOCKER_START=Docker Desktop nao esta rodando. Iniciando..."
set "M_DOCKER_READY=Docker pronto."
set "M_DOCKER_FAIL=[ERRO] O Docker nao respondeu em 3 minutos. Abra o Docker Desktop e tente de novo."
set "M_BUILD=Imagem depthpro2:local nao encontrada. Construindo (so na primeira vez)..."
set "M_BUILD_FAIL=[ERRO] Falha no build."
set "DEC=,"
exit /b 0

rem ---------------------------------------------------------------
:choose_model
echo.
echo %M_MODEL%
echo   1 = depthpro2-s  (%M_MODEL_S%)
echo   2 = depthpro2-b
echo   3 = depthpro2-l
echo   4 = depthpro2-h  (%M_MODEL_H%)
choice /c 1234 /n /m "%M_CHOOSE%"
if errorlevel 4 (set "MODEL=depthpro2-h") else if errorlevel 3 (set "MODEL=depthpro2-l") else if errorlevel 2 (set "MODEL=depthpro2-b") else (set "MODEL=depthpro2-s")
echo %M_USING% %MODEL%
exit /b 0

rem ---------------------------------------------------------------
:validate
rem Confere o arquivo e copia para input se preciso / Checks the file, copies it into input if needed
set "SRC=%~1"
set "FNAME=%~nx1"
set "EXT=%~x1"
set "SRCDIR=%~dp1"
if exist "%SRC%" goto found_path
if exist "input\%FNAME%" goto ready
echo.
echo %M_NOT_FOUND% "%SRC%"
exit /b 1

:found_path
if /i "%SRCDIR%"=="%ROOT%input\" goto ready
echo %M_COPYING% "%FNAME%"
copy /y "%SRC%" "input\%FNAME%" >nul || (echo %M_COPY_FAIL% & exit /b 1)

:ready
set /a VALID+=1
exit /b 0

rem ---------------------------------------------------------------
:process
call :validate "%~1" || exit /b 1
set "EXTRA=--save-png16 --save-npz"
for %%E in (.mp4 .mov .m4v .avi .mkv .webm .mpg .mpeg .mts) do if /i "%EXT%"=="%%E" goto is_video
goto run

:is_video
echo.
echo "%FNAME%" %M_IS_VIDEO%
choice /c %YN% /m "%M_ASK_EXTRAS%"
if errorlevel 2 set "EXTRA="

:run
echo.
echo === %M_PROCESSING% "%FNAME%" %M_WITH% %MODEL% ===
call :vram_start
docker compose run --rm depthpro2 predict -i "/input/%FNAME%" -o /output -m %MODEL% %EXTRA%
set "RC=%errorlevel%"
call :vram_stop
call :vram_report
if not "%RC%"=="0" goto run_failed
exit /b 0

:run_failed
echo %M_FAILED% "%FNAME%". %M_SEE_ABOVE%
exit /b 1

rem ---------------------------------------------------------------
rem VRAM: vram-monitor.ps1 roda em segundo plano, sem mostrar nada
rem VRAM: vram-monitor.ps1 runs silently in the background
:vram_start
set "VRAMDIR="
where nvidia-smi >nul 2>&1 || (echo %M_NO_SMI% & exit /b 0)
set "VRAMDIR=%TEMP%\depthpro2-vram-%RANDOM%%RANDOM%"
mkdir "%VRAMDIR%" >nul 2>&1
start "" /b powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%vram-monitor.ps1" -Dir "%VRAMDIR%"
set /a W=0
:vram_wait_ready
if exist "%VRAMDIR%\ready" exit /b 0
set /a W+=1
if %W% geq 20 exit /b 0
ping -n 2 127.0.0.1 >nul
goto vram_wait_ready

:vram_stop
if not defined VRAMDIR exit /b 0
echo.>"%VRAMDIR%\stop"
set /a W=0
:vram_wait_result
if exist "%VRAMDIR%\result.txt" exit /b 0
set /a W+=1
if %W% geq 15 exit /b 0
ping -n 2 127.0.0.1 >nul
goto vram_wait_result

:vram_report
if not defined VRAMDIR exit /b 0
if not exist "%VRAMDIR%\result.txt" goto vram_cleanup
set "VR_TASKMB=" & set "VR_PEAKMB=" & set "VR_BASEMB=" & set "VR_TOTALMB=" & set "VR_SECS="
for /f "usebackq tokens=1,* delims==" %%A in ("%VRAMDIR%\result.txt") do set "VR_%%A=%%B"
if not defined VR_TASKMB goto vram_cleanup
if not defined VR_SECS set "VR_SECS=0"
call :fmt_gb %VR_TASKMB% G_TASK
call :fmt_gb %VR_PEAKMB% G_PEAK
call :fmt_gb %VR_BASEMB% G_BASE
call :fmt_gb %VR_TOTALMB% G_TOTAL
set /a T_H=VR_SECS/3600, T_M=(VR_SECS%%3600)/60, T_S=VR_SECS%%60
echo.
echo ----- VRAM: "%FNAME%" (%MODEL%) -----
echo   %M_VRAM_TASK% %G_TASK% GB
echo   %M_VRAM_GPU% %G_PEAK% GB %M_OF% %G_TOTAL% GB  (%M_BEFORE% %G_BASE% GB)
echo   %M_TIME% %T_H%h %T_M%m %T_S%s
echo ------------------------------------------
if %VR_TASKMB% gtr %MAXTASKMB% set "MAXTASKMB=%VR_TASKMB%"
set /a NFILES+=1
:vram_cleanup
rd /s /q "%VRAMDIR%" >nul 2>&1
exit /b 0

rem MB (%1) -> GB com 2 casas / with 2 decimals, guardado em / stored in %2
:fmt_gb
set /a _I=%1/1024, _D=(%1%%1024)*100/1024
if %_D% lss 10 set "_D=0%_D%"
set "%2=%_I%%DEC%%_D%"
exit /b 0

rem ---------------------------------------------------------------
:ensure_docker
docker info >nul 2>&1 && exit /b 0
echo %M_DOCKER_START%
if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
set /a TRIES=0
:wait_docker
timeout /t 5 /nobreak >nul
docker info >nul 2>&1 && (echo %M_DOCKER_READY% & exit /b 0)
set /a TRIES+=1
if %TRIES% lss 36 goto wait_docker
echo %M_DOCKER_FAIL%
exit /b 1

:ensure_image
docker image inspect depthpro2:local >nul 2>&1 && exit /b 0
echo %M_BUILD%
docker compose build || (echo %M_BUILD_FAIL% & exit /b 1)
exit /b 0

rem ---------------------------------------------------------------
:end
echo.
pause
:quit
endlocal
exit /b 0
