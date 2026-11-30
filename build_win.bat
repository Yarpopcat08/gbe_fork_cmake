@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"

set "PRESET=windows-x64-release"
set "TARGET="
set "BUILD_DEPS="
set "JOBS="

:args_loop
if "%~1" equ "" goto :args_done
if "%~1" equ "--preset" (
    set "PRESET=%~2"
    shift /1
) else if "%~1" equ "--target" (
    set "TARGET=%~2"
    shift /1
) else if "%~1" equ "--deps" (
    set "BUILD_DEPS=ON"
) else if "%~1" equ "--no-deps" (
    set "BUILD_DEPS=OFF"
) else if "%~1" equ "--j" (
    set "JOBS=%~2"
    shift /1
) else if "%~1" equ "--list" (
    cmake --list-presets
    goto :eof
) else if "%~1" equ "--help" (
    goto :help_page
) else (
    1>&2 echo:Unknown argument: %~1
    goto :end_error
)
shift /1
goto :args_loop

:args_done
if not defined JOBS (
    set "JOBS=2"
    if defined NUMBER_OF_PROCESSORS (
        set /a "JOBS=%NUMBER_OF_PROCESSORS% * 70 / 100"
        if !JOBS! lss 1 set "JOBS=1"
    )
)

set "EXTRA_ARGS="
if defined BUILD_DEPS set "EXTRA_ARGS=-DGBE_BUILD_DEPS=%BUILD_DEPS%"

echo:==^> Configuring preset: %PRESET%
cmake --preset "%PRESET%" %EXTRA_ARGS%
if errorlevel 1 goto :end_error

if defined TARGET (
    echo:==^> Building target: %TARGET%
    cmake --build --preset "%PRESET%" --parallel %JOBS% --target "%TARGET%"
) else if "%BUILD_DEPS%"=="ON" (
    echo:==^> Building dependencies
    cmake --build --preset "%PRESET%" --parallel %JOBS% --target gbe_deps
    if errorlevel 1 goto :end_error
    echo:==^> Building emulator targets
    cmake --build --preset "%PRESET%" --parallel %JOBS%
) else (
    echo:==^> Building
    cmake --build --preset "%PRESET%" --parallel %JOBS%
)
if errorlevel 1 goto :end_error
exit /b 0

:help_page
echo:Usage: build_win.bat [options]
echo:
echo:Options:
echo:  --preset ^<name^>   CMake configure/build preset (default: windows-x64-release)
echo:  --target ^<name^>   Build one target instead of the whole preset
echo:  --deps            Build dependencies first
echo:  --no-deps         Do not build dependencies
echo:  --j ^<count^>       Parallel build jobs (default: 70%% of CPU cores)
echo:  --list            List available presets
echo:  --help            Show this page
exit /b 0

:end_error
exit /b 1
