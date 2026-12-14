@echo off
rem ==========================================================================
rem  admin_88_16.bat - автоматизація системного та мережного адміністрування
rem  робочої станції Windows-мережі (ЛР6, «Комп'ютерні мережі»)
rem  Автор: Лоскучерявий Д. В., гр. ВТ-24-1, варіант N=16, G=88
rem
rem  Проект мережі (рис. 1 методички):
rem      R-88-16-1 (шлюз) --- SW-88-16-1 --- Serv-88-16-1, Serv-88-16-2,
rem                                          WS-88-16-1,   WS-88-16-2
rem
rem  Виклик:  admin_88_16.bat          - інтерактивне меню (choice)
rem           admin_88_16.bat /auto    - виконати всі блоки сценарію поспіль
rem  Параметри можна перевизначити змінними середовища ДО запуску:
rem           set SRV1=...  set SRV2=...  set GW=...  set STUDENT_DIR=...
rem ==========================================================================
setlocal EnableExtensions EnableDelayedExpansion
rem UTF-8, щоб коректно виводився український текст цього файлу
chcp 65001 >nul
title Адміністрування WS-88-16 (Лоскучерявий Д. В.)
color 1F

rem ---------- 0. Налаштування (значення за замовчуванням з проекту мережі) ----
if not defined SRV1_NAME   set "SRV1_NAME=Serv-88-16-1"
if not defined SRV2_NAME   set "SRV2_NAME=Serv-88-16-2"
if not defined SRV1        set "SRV1=10.88.16.10"
if not defined SRV2        set "SRV2=10.88.16.11"
rem шлюз: якщо не задано - визначаємо автоматично з таблиці маршрутизації
if not defined GW (
    for /f "tokens=3" %%g in ('route print -4 0.0.0.0 ^| findstr /R /C:"^ *0\.0\.0\.0  *0\.0\.0\.0 "') do (
        if not defined GW set "GW=%%g"
    )
)
if not defined GW set "GW=10.88.16.1"
rem спільні ресурси, які треба підключити з сервера
set "SHARE_LABS=Labs-88-16"
set "SHARE_TESTS=Tests-88-16"
set "SHARE_PRN=Printer-88-16"
rem особиста папка студента на локальному диску
if not defined STUDENT_DIR set "STUDENT_DIR=%SystemDrive%\Students\Loskucheriavyi_88_16"
rem лог-файл поруч зі скриптом
set "LOG=%~dp0log_88_16.txt"
rem лічильники для підсумку
set /a OKCNT=0, ERRCNT=0
set "REACH="

rem ---------- перевірка прав адміністратора (net session працює лише з ними) ----
net session >nul 2>&1
if %errorlevel%==0 (set "ISADMIN=1") else (set "ISADMIN=0")

call :log "=================================================================="
call :log "Старт сценарію: %DATE% %TIME%   (адміністратор: !ISADMIN!)"
call :log "SRV1=%SRV1_NAME% [%SRV1%]  SRV2=%SRV2_NAME% [%SRV2%]  GW=[%GW%]"

if /I "%~1"=="/auto" goto :ALL

rem ---------- Меню ----------------------------------------------------------
:MENU
echo.
echo  ===================  МЕНЮ АДМІНІСТРУВАННЯ WS-88-16  ===================
echo   1 - Інформація про станцію та користувача
echo   2 - Перевірка зв'язку з серверами та шлюзом
echo   3 - Статичні записи в ARP-таблиці
echo   4 - Синхронізація часу з сервером
echo   5 - Перепідключення мережних дисків і принтера
echo   6 - Особиста папка студента + копіювання з сервера
echo   7 - Повідомлення серверам
echo   A - Виконати ВСЕ поспіль
echo   Q - Вихід
choice /C 1234567AQ /N /M " Ваш вибір: "
rem errorlevel перевіряємо від більшого до меншого
if errorlevel 9 goto :END
if errorlevel 8 goto :ALL
if errorlevel 7 (call :B7_MSG & goto :MENU)
if errorlevel 6 (call :B6_FOLDER & goto :MENU)
if errorlevel 5 (call :B5_DRIVES & goto :MENU)
if errorlevel 4 (call :B4_TIME & goto :MENU)
if errorlevel 3 (call :B3_ARP & goto :MENU)
if errorlevel 2 (call :B2_PING & goto :MENU)
if errorlevel 1 (call :B1_INFO & goto :MENU)
goto :MENU

:ALL
call :B1_INFO
call :B2_PING
call :B3_ARP
call :B4_TIME
call :B5_DRIVES
call :B6_FOLDER
call :B7_MSG
goto :END

rem ==========================================================================
rem  БЛОК 1. Загальна інформація про робочу станцію та користувача
rem ==========================================================================
:B1_INFO
call :hdr "БЛОК 1. Інформація про робочу станцію та користувача"
call :log "Користувач        : %USERNAME%"
call :log "Мережна назва     : %COMPUTERNAME%"
call :log "Домен/роб. група  : %USERDOMAIN%"
for /f "tokens=2 delims=[]" %%v in ('ver') do call :log "Версія ОС         : %%v"
call :log "Тип ОС / процесор : %OS% / %PROCESSOR_ARCHITECTURE%, ядер: %NUMBER_OF_PROCESSORS%"
for /f "tokens=3" %%w in ('net config workstation ^| findstr /C:"Workstation domain"') do call :log "Робоча група(net) : %%w"
rem параметри адресації активних адаптерів: IPv4, маска, шлюз
rem ім'я адаптера запам'ятовуємо і друкуємо лише для адаптерів, що мають IPv4
set "AD="
for /f "tokens=1,* delims=:" %%a in ('ipconfig ^| findstr /C:"IPv4" /C:"Subnet Mask" /C:"Default Gateway" /C:"adapter"') do (
    set "k=%%a"
    set "v=%%b"
    if "!v!"=="" (
        set "AD=%%a"
    ) else (
        if defined AD (call :log "  [!AD!]" & set "AD=")
        call :log "    !k:  =!:!v!"
    )
)
for /f "tokens=2 delims=:" %%d in ('ipconfig /all ^| findstr /C:"DNS Servers"') do call :log "  DNS-сервер       :%%d"
set /a OKCNT+=1
exit /b 0

rem ==========================================================================
rem  БЛОК 2. Перевірка зв'язку з основним/допоміжним сервером і шлюзом
rem ==========================================================================
:B2_PING
call :hdr "БЛОК 2. Перевірка зв'язку (ping -n 2 -w 1000)"
set "REACH="
set "PINGED=1"
set "SRV1_OK=0" & set "SRV2_OK=0" & set "GW_OK=0"
rem цикл FOR по списку "ім'я=адреса"
for %%h in ("SRV1=%SRV1%" "SRV2=%SRV2%" "GW=%GW%") do (
    for /f "tokens=1,2 delims==" %%i in (%%h) do (
        rem успіх визначаємо за наявністю TTL= у відповіді (а не лише за errorlevel,
        rem бо "Destination host unreachable" від шлюзу теж дає код 0)
        ping -n 2 -w 1000 %%j | %SystemRoot%\System32\findstr.exe /C:"TTL=" >nul
        if !errorlevel!==0 (
            set "%%i_OK=1"
            rem адресу додаємо до списку лише один раз (SRV і GW можуть збігатися)
            if not defined SEEN_%%j (set "SEEN_%%j=1" & set "REACH=!REACH! %%j")
            call :log "  [OK ] %%i  %%j  - вузол доступний"
        ) else (
            call :log "  [ERR] %%i  %%j  - вузол НЕДОСТУПНИЙ"
            set /a ERRCNT+=1
        )
    )
)
call :log "  Доступні вузли:!REACH!"
set /a OKCNT+=1
exit /b 0

rem ==========================================================================
rem  БЛОК 3. Постійні (static) записи в ARP-таблиці для доступних вузлів
rem ==========================================================================
:B3_ARP
call :hdr "БЛОК 3. Статичні записи ARP для доступних вузлів"
if not defined PINGED call :B2_PING
if "!REACH!"=="" (call :log "  Немає доступних вузлів - ARP-таблицю не змінюємо" & exit /b 0)
for %%r in (!REACH!) do (
    set "MAC="
    rem MAC шукаємо в динамічній ARP-таблиці (рядок "  IP   MAC   dynamic")
    for /f "tokens=2" %%m in ('arp -a %%r 2^>nul ^| findstr /C:" %%r "') do set "MAC=%%m"
    if not defined MAC (
        call :log "  %%r - запису в ARP немає (вузол поза локальним сегментом, кадри йдуть на MAC шлюзу)"
    ) else if "!ISADMIN!"=="1" (
        arp -s %%r !MAC! >nul 2>&1 && (call :log "  [OK ] arp -s %%r !MAC!") || (call :log "  [ERR] arp -s %%r !MAC! - помилка" & set /a ERRCNT+=1)
    ) else (
        call :log "  [SKIP] %%r !MAC! - для arp -s потрібні права адміністратора"
        call :log "         (команда, що була б виконана: arp -s %%r !MAC!)"
    )
)
rem перевіряємо, чи з'явились статичні unicast-записи (без broadcast ff-ff і multicast 01-00-5e)
arp -a | findstr /R /C:"[0-9a-f][0-9a-f]-[0-9a-f][0-9a-f]-.*static" | findstr /V /C:"ff-ff-ff" /C:"01-00-5e" >nul
if !errorlevel!==0 (call :log "  Статичні unicast-записи присутні в ARP-таблиці") else (call :log "  Статичних unicast-записів у ARP-таблиці немає")
set /a OKCNT+=1
exit /b 0

rem ==========================================================================
rem  БЛОК 4. Синхронізація часу з основним або допоміжним сервером
rem ==========================================================================
:B4_TIME
call :hdr "БЛОК 4. Синхронізація часу"
if not defined PINGED call :B2_PING
set "TSRV="
if "!SRV1_OK!"=="1" (set "TSRV=%SRV1%") else if "!SRV2_OK!"=="1" set "TSRV=%SRV2%"
if not defined TSRV (
    call :log "  [ERR] Жоден сервер недоступний - синхронізацію часу пропущено"
    set /a ERRCNT+=1
    exit /b 0
)
call :log "  Сервер часу: !TSRV!"
if "!ISADMIN!"=="1" (
    net time \\!TSRV! /set /yes >>"%LOG%" 2>&1 && (call :log "  [OK ] Час синхронізовано") || (call :log "  [ERR] net time \\!TSRV! /set - помилка" & set /a ERRCNT+=1)
) else (
    rem без прав адміністратора лише запитуємо час сервера (зміна часу заборонена)
    net time \\!TSRV! >"%TEMP%\nt_88_16.txt" 2>&1
    if !errorlevel!==0 (
        for /f "usebackq delims=" %%t in ("%TEMP%\nt_88_16.txt") do call :log "  %%t"
    ) else (
        call :log "  [ERR] net time \\!TSRV!: сервер не надає службу часу SMB/RPC"
        set /a ERRCNT+=1
    )
    call :log "  [SKIP] net time /set потребує прав адміністратора"
)
exit /b 0

rem ==========================================================================
rem  БЛОК 5. Відключення всіх мережних ресурсів і підключення потрібних
rem ==========================================================================
:B5_DRIVES
call :hdr "БЛОК 5. Мережні диски та принтер"
if not defined PINGED call :B2_PING
set "FSRV="
if "!SRV1_OK!"=="1" (set "FSRV=%SRV1%") else if "!SRV2_OK!"=="1" set "FSRV=%SRV2%"
if not defined FSRV (
    call :log "  [ERR] Основний і допоміжний сервери недоступні - підключення ресурсів пропущено"
    call :log "        (наявні підключення НЕ видаляємо, щоб не залишити користувача без дисків)"
    set /a ERRCNT+=1
    exit /b 0
)
call :log "  Файловий сервер: \\!FSRV!"
rem відключаємо всі підключення лише якщо вони взагалі є
net use | findstr /C:"\\" >nul && (net use * /delete /yes >>"%LOG%" 2>&1 & call :log "  Усі мережні підключення відключено") || call :log "  Активних мережних підключень немає"
for %%s in ("L:=%SHARE_LABS%" "T:=%SHARE_TESTS%") do (
    for /f "tokens=1,2 delims==" %%d in (%%s) do (
        net use %%d \\!FSRV!\%%e /persistent:no >nul 2>&1
        if !errorlevel!==0 (call :log "  [OK ] %%d = \\!FSRV!\%%e") else (call :log "  [ERR] %%d = \\!FSRV!\%%e - ресурс недоступний" & set /a ERRCNT+=1)
    )
)
rem мережний принтер - як пристрій LPT2
net use LPT2: \\!FSRV!\%SHARE_PRN% /persistent:no >nul 2>&1
if !errorlevel!==0 (call :log "  [OK ] LPT2: = \\!FSRV!\%SHARE_PRN%") else (call :log "  [ERR] Принтер \\!FSRV!\%SHARE_PRN% недоступний" & set /a ERRCNT+=1)
net use >>"%LOG%" 2>&1
exit /b 0

rem ==========================================================================
rem  БЛОК 6. Особиста папка студента, повний доступ, копіювання з сервера
rem ==========================================================================
:B6_FOLDER
call :hdr "БЛОК 6. Особиста папка студента"
if not exist "%STUDENT_DIR%" (
    mkdir "%STUDENT_DIR%" 2>nul && call :log "  [OK ] Створено %STUDENT_DIR%" || (call :log "  [ERR] Не вдалося створити %STUDENT_DIR%" & set /a ERRCNT+=1 & exit /b 1)
) else call :log "  Папка вже існує: %STUDENT_DIR%"
rem повний доступ (F) для поточного користувача з успадкуванням на файли (OI) і підпапки (CI)
icacls "%STUDENT_DIR%" /grant "%USERNAME%:(OI)(CI)F" >nul 2>&1 && call :log "  [OK ] icacls: %USERNAME% - повний доступ (OI)(CI)F" || (call :log "  [ERR] icacls - помилка" & set /a ERRCNT+=1)
rem icacls запускаємо з самої папки (".") - так у виводі немає довгого шляху
pushd "%STUDENT_DIR%"
for /f "tokens=*" %%a in ('icacls . ^| findstr /C:"%USERNAME%"') do call :log "        %%a"
popd
if not defined PINGED call :B2_PING
set "CSRV="
if "!SRV1_OK!"=="1" (set "CSRV=%SRV1%") else if "!SRV2_OK!"=="1" set "CSRV=%SRV2%"
set "COPIED=0"
if defined CSRV (
    if exist "\\!CSRV!\%SHARE_LABS%\" (
        xcopy "\\!CSRV!\%SHARE_LABS%\*" "%STUDENT_DIR%\" /E /I /Y /Q >>"%LOG%" 2>&1 && set "COPIED=1"
    )
)
if "!COPIED!"=="1" (
    call :log "  [OK ] Скопійовано файли з \\!CSRV!\%SHARE_LABS%"
) else (
    if defined CSRV (call :log "  [ERR] Ресурс \\!CSRV!\%SHARE_LABS% недоступний - зберігаю лише локальний звіт") else (call :log "  [ERR] Сервери недоступні - зберігаю лише локальний звіт")
    set /a ERRCNT+=1
    ipconfig /all >"%STUDENT_DIR%\ipconfig_%COMPUTERNAME%.txt" 2>&1
)
set /a FCNT=0
for %%f in ("%STUDENT_DIR%\*") do set /a FCNT+=1
call :log "  Файлів у папці: !FCNT!"
exit /b 0

rem ==========================================================================
rem  БЛОК 7. Повідомлення серверам у разі успішного виконання сценарію
rem ==========================================================================
:B7_MSG
call :hdr "БЛОК 7. Повідомлення на сервери"
if not "!ERRCNT!"=="0" (
    call :log "  Сценарій виконано з помилками (!ERRCNT!) - повідомлення не надсилаються"
    exit /b 0
)
rem net send вилучено з Windows Vista+, замість неї - msg (служба термінальних сесій)
for %%s in ("%SRV1%" "%SRV2%") do (
    msg * /server:%%~s /time:30 "WS %COMPUTERNAME% (%USERNAME%): сценарій ЛР6 виконано успішно %DATE% %TIME%" >nul 2>&1
    if !errorlevel!==0 (call :log "  [OK ] Повідомлення надіслано на %%~s") else (call :log "  [ERR] Не вдалося надіслати повідомлення на %%~s")
)
exit /b 0

rem ==========================================================================
rem  Допоміжні підпрограми
rem ==========================================================================
:hdr
echo.
echo ------------------------------------------------------------------
>>"%LOG%" echo ------------------------------------------------------------------
call :log "%~1"
exit /b 0

:log
rem вивід одночасно в консоль і в лог-файл
echo %~1
>>"%LOG%" echo %~1
exit /b 0

:END
call :hdr "ПІДСУМОК"
call :log "Помилок/недоступних ресурсів: !ERRCNT!. Лог: %LOG%"
call :log "Завершено: %DATE% %TIME%"
if !ERRCNT! GTR 0 (color 4F) else (color 2F)
endlocal
exit /b 0
