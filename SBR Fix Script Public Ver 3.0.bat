@echo off
setlocal enabledelayedexpansion


echo.
echo ===================================================
echo        Steel Ball Run Ending Fix Script
echo ===================================================
echo.

:: Drive Selection 
set /p "ORIG_DRI=Enter the drive letter for the folder with the file (e.g., C:): "
set "DRV=%ORIG_DRI%"
if not exist "%DRV%\" (
    echo [ERROR] The drive "%ORIG_DRI%" was not found.
    pause
    exit /b
)

:: Directory Selection
set /p "ORIG_DIR=Enter the complete path for the folder where the file is (e.g., C:\Downloads\Jojo): "
if not exist "%ORIG_DIR%" (
    echo [ERROR] The directory "%ORIG_DIR%" was not found.
    pause
    exit /b
else cd "%ORIG_DIR%"
)

:: Original file name request
set /p "ORIG_FILE=Enter the original video filename (e.g., original.mkv): "
if not exist "%ORIG_FILE%" (
    echo [ERROR] The file "%ORIG_FILE%" was not found in this folder.
    pause
    exit /b
)

:: Set file name and extension for the output based on input
for %%F in ("%ORIG_FILE%") do (
    set "FILE_NAME=%%~nF"
    set "FILE_EXT=%%~xF"
)
set "OUT_FILE=!FILE_NAME! - FIXED!FILE_EXT!"

:: 2. Get the Target Audio Track Number because stupid ffmpeg cant use a couple brain cells to do it itself
set /p "TRACK_NUM=Enter the audio track number to splice into (e.g., 1 or 2): "
:: Convert user track 1,2 to FFmpeg index 0,1 because im lazy
set /a "FF_TRACK_INDEX=%TRACK_NUM% - 1"

:: Count how many audio tracks are actually in the original file
set "ACTUAL_TRACKS=0"
for /f %%A in ('ffmpeg -i "%ORIG_FILE%" 2^>^&1 ^| find /c "Audio:"') do set "ACTUAL_TRACKS=%%A"

set "SKIP_AUDIO=0"
if %FF_TRACK_INDEX% geq %ACTUAL_TRACKS% (
    echo [WARNING] Requested Track %TRACK_NUM% does not exist in this file ^(%ACTUAL_TRACKS% available^).
    echo           Audio splicing will be SKIPPED. Original audio will be preserved.
    set "SKIP_AUDIO=1"
)

:: Set splice starting time
set /p "START_TIME=Enter the start time (Format: HH:MM:SS.XXX): "

echo.
echo Calculating ADELAY and variables
echo.

:: Powershell math
for /f "tokens=1,2,3" %%A in ('powershell -Command ^
    "$timeStr = '%START_TIME%';" ^
    "$tsStart = [TimeSpan]::Parse($timeStr);" ^
    "$secStart = [math]::Round($tsStart.TotalSeconds, 3);" ^
    "$msDelay = [math]::Round($tsStart.TotalMilliseconds);" ^
    "$secEnd = [math]::Round($secStart + 90.0, 3);" ^
    "Write-Output \"$secStart $secEnd $msDelay\""') do (
    set "START_SEC=%%A"
    set "END_SEC=%%B"
    set "ADELAY_MS=%%C"
)

:: Verify valid entry
if "%START_SEC%"=="" (
    echo Invalid time format, use HH:MM:SS.XXX
    pause
    exit /b
)

:: Lists variables
echo Variables:
echo   - Start Point: %START_SEC% seconds
echo   - End Point:   %END_SEC% seconds
echo   - Audio Delay: %ADELAY_MS% ms
echo   - Target File: %OUT_FILE%
:: echo the determined audio track
if "!SKIP_AUDIO!"=="1" (
    echo   - Audio Track: SKIPPED ^(Preserving All Original Audio^)
) else (
    echo   - Audio Track: Target Track %TRACK_NUM% ^(FFmpeg index %FF_TRACK_INDEX%^)
)
echo.
echo Press any key to continue if the variables are correct
pause >nul

:: Determine the filter and set the map and filter string based on that, also making the ffmpeg command shorter is a bonus
if "!SKIP_AUDIO!"=="1" (
    set "FILTER_STR=[1:v]setpts=PTS-STARTPTS+%START_SEC%/TB[delayed_v]; [0:v][delayed_v]overlay=enable=between(t\,%START_SEC%\,%END_SEC%):x=0:y=0[outv]"
    set "MAP_STR=-map "[outv]" -map 0:a -map 0:s?"
    set "AUDIO_ENCODE_STR=-c:a copy"
) else (
    set "FILTER_STR=[1:v]setpts=PTS-STARTPTS+%START_SEC%/TB[delayed_v]; [0:v][delayed_v]overlay=enable=between(t\,%START_SEC%\,%END_SEC%):x=0:y=0[outv]; [0:a:%FF_TRACK_INDEX%]volume=enable=between(t\,%START_SEC%\,%END_SEC%):volume=0[muted_a0]; [1:a]adelay=%ADELAY_MS%^|%ADELAY_MS%[delayed_splice]; [muted_a0][delayed_splice]amix=inputs=2:duration=first:dropout_transition=0[outa0]"
    
    :: More confirmation that the track count has been accounted for, hate ffmpeg
    set "MAP_STR=-map "[outv]""
    set /a "MAX_IDX=%ACTUAL_TRACKS% - 1"
    for /l %%I in (0,1,!MAX_IDX!) do (
        if %%I==%FF_TRACK_INDEX% (
            set "MAP_STR=!MAP_STR! -map "[outa0]""
        ) else (
            set "MAP_STR=!MAP_STR! -map 0:a:%%I"
        )
    )
    set "MAP_STR=!MAP_STR! -map 0:s?"
    set "AUDIO_ENCODE_STR=-c:a:0 copy -c:a:1 copy -c:a:2 copy -c:a:%FF_TRACK_INDEX% aac -b:a:%FF_TRACK_INDEX% 128k -metadata:s:a:%FF_TRACK_INDEX% language=jpn"
)

:: First ffmpeg script pass
:: Old ffmpeg first script = ffmpeg -y -i "%ORIG_FILE%" -i "splice.webm" -filter_complex "[1:v]setpts=PTS-STARTPTS+%START_SEC%/TB[delayed_v]; [0:v][delayed_v]overlay=enable=between(t\,%START_SEC%\,%END_SEC%):x=0:y=0[outv]; [0:a:0]volume=enable=between(t\,%START_SEC%\,%END_SEC%):volume=0[muted_a0]; [1:a]adelay=%ADELAY_MS%^|%ADELAY_MS%[delayed_splice]; [muted_a0][delayed_splice]amix=inputs=2:duration=first:dropout_transition=0[outa0]" -map "[outv]" -map "[outa0]" -map 0:a:1 -map 0:s -c:v libx264 -profile:v main -pix_fmt yuv420p -r 24000/1001 -refs 3 -b:v 5000k -maxrate 7500k -bufsize 10000k -pass 1 -c:a:0 aac -b:a:0 128k -metadata:s:a:0 language=jpn -c:a:1 copy -c:s copy -f matroska NUL
ffmpeg -y -i "%ORIG_FILE%" -i "splice.webm" -filter_complex "!FILTER_STR!" !MAP_STR! -c:v libx264 -profile:v main -pix_fmt yuv420p -r 24000/1001 -refs 3 -b:v 5000k -maxrate 7500k -bufsize 10000k -pass 1 !AUDIO_ENCODE_STR! -c:s copy -f matroska NUL

echo.
echo First pass completed
echo Press any key to start pass 2
pause >nul

:: Second ffmpeg script pass
:: Old ffmpeg second script = ffmpeg -y -i "%ORIG_FILE%" -i "splice.webm" -filter_complex "[1:v]setpts=PTS-STARTPTS+%START_SEC%/TB[delayed_v]; [0:v][delayed_v]overlay=enable=between(t\,%START_SEC%\,%END_SEC%):x=0:y=0[outv]; [0:a:0]volume=enable=between(t\,%START_SEC%\,%END_SEC%):volume=0[muted_a0]; [1:a]adelay=%ADELAY_MS%^|%ADELAY_MS%[delayed_splice]; [muted_a0][delayed_splice]amix=inputs=2:duration=first:dropout_transition=0[outa0]" -map "[outv]" -map "[outa0]" -map 0:a:1 -map 0:s -c:v libx264 -profile:v main -pix_fmt yuv420p -r 24000/1001 -refs 3 -b:v 5000k -maxrate 7500k -bufsize 10000k -pass 2 -c:a:0 aac -b:a:0 128k -metadata:s:a:0 language=jpn -c:a:1 copy -c:s copy "%OUT_FILE%"
ffmpeg -y -i "%ORIG_FILE%" -i "splice.webm" -filter_complex "!FILTER_STR!" !MAP_STR! -c:v libx264 -profile:v main -pix_fmt yuv420p -r 24000/1001 -refs 3 -b:v 5000k -maxrate 7500k -bufsize 10000k -pass 2 !AUDIO_ENCODE_STR! -c:s copy "%OUT_FILE%"

echo.
echo Script success, %OUT_FILE% created
echo Remember to delete ffmpeg2pass-0.log.mbtree and ffmpeg2pass-0.log
echo Press any key to exit.
pause >nul

