include_guard(GLOBAL)

# ---------------------------------------------------------------------------
# Target platform
# ---------------------------------------------------------------------------
if(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    set(GBE_OS "windows")
    set(GBE_OS_DIR "win")
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(GBE_OS "linux")
    set(GBE_OS_DIR "linux")
elseif(CMAKE_SYSTEM_NAME STREQUAL "Android")
    set(GBE_OS "android")
    set(GBE_OS_DIR "android")
else()
    message(FATAL_ERROR
        "Unsupported target platform '${CMAKE_SYSTEM_NAME}'. "
        "This build currently supports Windows and Linux.")
endif()

if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Windows")
    set(GBE_HOST_OS_DIR "win")
    set(GBE_HOST_EXECUTABLE_SUFFIX ".exe")
elseif(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
    set(GBE_HOST_OS_DIR "linux")
    set(GBE_HOST_EXECUTABLE_SUFFIX "")
else()
    message(FATAL_ERROR
        "Unsupported host platform '${CMAKE_HOST_SYSTEM_NAME}'.")
endif()

# ---------------------------------------------------------------------------
# Target architecture
# ---------------------------------------------------------------------------
set(GBE_ARCH "" CACHE STRING "Target architecture: x86, x64, or arm64")

if(NOT GBE_ARCH)
    if(CMAKE_GENERATOR_PLATFORM)
        string(TOLOWER "${CMAKE_GENERATOR_PLATFORM}" _gbe_generator_platform)
        if(_gbe_generator_platform MATCHES "arm64|aarch64")
            set(_gbe_detected_arch "arm64")
        elseif(_gbe_generator_platform MATCHES "win32|x86")
            set(_gbe_detected_arch "x86")
        else()
            set(_gbe_detected_arch "x64")
        endif()
    elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
        if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
            set(_gbe_detected_arch "arm64")
        else()
            set(_gbe_detected_arch "x64")
        endif()
    elseif(CMAKE_SIZEOF_VOID_P EQUAL 4)
        set(_gbe_detected_arch "x86")
    else()
        message(FATAL_ERROR "Unable to determine the target architecture.")
    endif()

    set(GBE_ARCH "${_gbe_detected_arch}" CACHE STRING
        "Target architecture: x86, x64, or arm64" FORCE)
endif()

string(TOLOWER "${GBE_ARCH}" GBE_ARCH)
if(NOT GBE_ARCH MATCHES "^(x86|x64|arm64)$")
    message(FATAL_ERROR
        "Invalid GBE_ARCH='${GBE_ARCH}'. Expected one of: x86, x64, arm64.")
endif()

if(GBE_ARCH STREQUAL "x86")
    set(GBE_DEP_SUFFIX "32")
    set(GBE_PLATFORM_NAME "x86")
elseif(GBE_ARCH STREQUAL "arm64")
    set(GBE_DEP_SUFFIX "arm")
    set(GBE_PLATFORM_NAME "ARM64")
else()
    set(GBE_DEP_SUFFIX "64")
    set(GBE_PLATFORM_NAME "x64")
endif()

# ---------------------------------------------------------------------------
# Host architecture (needed for the protobuf compiler when cross-compiling)
# ---------------------------------------------------------------------------
if(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
    set(GBE_HOST_ARCH "arm64")
elseif(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64|AMD64|x64)$")
    set(GBE_HOST_ARCH "x64")
elseif(CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(i[3-6]86|x86|X86)$")
    set(GBE_HOST_ARCH "x86")
else()
    set(GBE_HOST_ARCH "${GBE_ARCH}")
endif()

if(GBE_HOST_ARCH STREQUAL "x86")
    set(GBE_HOST_DEP_SUFFIX "32")
elseif(GBE_HOST_ARCH STREQUAL "arm64")
    set(GBE_HOST_DEP_SUFFIX "arm")
else()
    set(GBE_HOST_DEP_SUFFIX "64")
endif()

# ---------------------------------------------------------------------------
# Options
# ---------------------------------------------------------------------------
option(GBE_BUILD_DEPS "Build the bundled third-party dependencies" OFF)
option(GBE_BUILD_EXPERIMENTAL "Build experimental API/client targets" ON)
option(GBE_BUILD_TESTS "Build test programs" ON)
option(GBE_BUILD_TOOLS "Build helper tools" ON)
option(GBE_WITH_SDL "Link the SDL3 dependency" ON)
option(GBE_WITH_VOICE "Build voice chat support and its audio dependencies" ON)
option(GBE_WITH_GAMEPAD "Build gamepad support" ON)
option(GBE_WITH_OVERLAY "Build the in-game overlay" ON)
option(GBE_BUILD_TARGET_PROTOC "Build protoc for the target platform" ON)
option(GBE_WIN_RESOURCES "Embed Windows resource files" ON)
option(GBE_WIN_DOS_STUB "Patch the DOS stub of Windows binaries" OFF)
option(GBE_WIN_SIGN "Sign Windows binaries with the helper script" OFF)
option(GBE_RUN_TESTS_ON_BUILD "Run tests after building them" OFF)
option(GBE_LIBUNWIND "Link with libunwind" OFF)
if(ANDROID)
    set(GBE_LIBUNWIND ON)
endif()
if(GBE_LIBUNWIND AND WIN32)
    message(FATAL_ERROR
        "GBE_LIBUNWIND is only supported for local unwinding on Linux and Android targets.")
endif()

set(GBE_BUILD_STRING "" CACHE STRING "String embedded in the binary")
if(NOT GBE_BUILD_STRING)
    string(TIMESTAMP GBE_BUILD_STRING "%Y_%m_%d-%H_%M_%S")
    set(GBE_BUILD_STRING "${GBE_BUILD_STRING}" CACHE STRING
        "String embedded in the binary" FORCE)
endif()

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
set(GBE_OUTPUT_ROOT "${CMAKE_SOURCE_DIR}/build/${GBE_OS_DIR}" CACHE PATH
    "Base directory for build artifacts")
set(GBE_DEPS_ROOT "${CMAKE_SOURCE_DIR}/build/deps/${GBE_OS_DIR}" CACHE PATH
    "Base directory containing the third-party dependencies")
set(GBE_HOST_DEPS_ROOT "${CMAKE_SOURCE_DIR}/build/deps/${GBE_HOST_OS_DIR}" CACHE PATH
    "Base directory containing host dependencies and host tools")
set(GBE_DEPS_BUILD_DIR "${GBE_DEPS_ROOT}/_build${GBE_DEP_SUFFIX}" CACHE PATH
    "Scratch/build directory used while building third-party dependencies")
set(GBE_DEPS_TOOLCHAIN_FILE "" CACHE FILEPATH
    "Optional CMake toolchain file used while building third-party dependencies")
set(GBE_MESON_CROSS_FILE "" CACHE FILEPATH
    "Optional Meson cross file used while building Meson-based dependencies")

set(GBE_DEPS_INSTALL_SUFFIX "install${GBE_DEP_SUFFIX}")
set(GBE_CONFIG_DIR "$<LOWER_CASE:$<CONFIG>>")

# A Linux-hosted MinGW build is case-sensitive while Windows source files
# commonly write system headers with mixed case. Provide tiny forwarding
# headers for the few names used by the project.
if(MINGW)
    set(GBE_MINGW_COMPAT_INCLUDE "${CMAKE_BINARY_DIR}/mingw-compat")
    file(MAKE_DIRECTORY "${GBE_MINGW_COMPAT_INCLUDE}")
    file(WRITE "${GBE_MINGW_COMPAT_INCLUDE}/Windows.h"
        "#pragma once\n#include <windows.h>\n")
    file(WRITE "${GBE_MINGW_COMPAT_INCLUDE}/Softpub.h"
        "#pragma once\n#include <softpub.h>\n")
    file(WRITE "${GBE_MINGW_COMPAT_INCLUDE}/DbgHelp.h"
        "#pragma once\n#include <dbghelp.h>\n")
endif()

if(CMAKE_CONFIGURATION_TYPES)
    set(GBE_DEPS_MULTI_CONFIG TRUE)
else()
    set(GBE_DEPS_MULTI_CONFIG FALSE)
endif()

# Use a predictable build type for single-config generators.
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Build type" FORCE)
endif()

# ---------------------------------------------------------------------------
# Language and runtime settings
# ---------------------------------------------------------------------------
set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS ON) # gamepad.c uses POSIX/GNU functions

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_C_VISIBILITY_PRESET hidden)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)
set(CMAKE_VISIBILITY_INLINES_HIDDEN ON)

# The project always links the static MSVC runtime, including debug builds,
# because all dependencies are built with the release CRT.
if(MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded")
endif()

# ---------------------------------------------------------------------------
# Protobuf compiler
# ---------------------------------------------------------------------------
set(GBE_PROTOC_EXECUTABLE "" CACHE FILEPATH
    "Path to a host protoc executable (auto-detected when empty)")

if(NOT GBE_PROTOC_EXECUTABLE)
    set(_gbe_host_protoc
        "${GBE_HOST_DEPS_ROOT}/protobuf/install${GBE_HOST_DEP_SUFFIX}/bin/protoc${GBE_HOST_EXECUTABLE_SUFFIX}")
    set(_gbe_target_protoc
        "${GBE_DEPS_ROOT}/protobuf/install${GBE_DEP_SUFFIX}/bin/protoc${CMAKE_EXECUTABLE_SUFFIX}")

    if(EXISTS "${_gbe_host_protoc}")
        set(GBE_PROTOC_EXECUTABLE "${_gbe_host_protoc}" CACHE FILEPATH
            "Path to a host protoc executable" FORCE)
    elseif(EXISTS "${_gbe_target_protoc}")
        set(GBE_PROTOC_EXECUTABLE "${_gbe_target_protoc}" CACHE FILEPATH
            "Path to a host protoc executable" FORCE)
    elseif(GBE_BUILD_DEPS)
        # A host tool is required when the target executable cannot run on
        # the build host (for example Linux -> Windows or Android).
        if(GBE_HOST_OS_DIR STREQUAL GBE_OS_DIR AND GBE_HOST_ARCH STREQUAL GBE_ARCH)
            set(GBE_PROTOC_EXECUTABLE "${_gbe_target_protoc}" CACHE FILEPATH
                "Path to a host protoc executable" FORCE)
        elseif(GBE_ARCH STREQUAL "x86")
            set(GBE_PROTOC_EXECUTABLE "${_gbe_target_protoc}" CACHE FILEPATH
                "Path to a host protoc executable" FORCE)
        else()
            set(GBE_PROTOC_EXECUTABLE "${_gbe_host_protoc}" CACHE FILEPATH
                "Path to a host protoc executable" FORCE)
        endif()
    else()
        find_program(_gbe_protoc_program NAMES protoc)
        if(_gbe_protoc_program)
            set(GBE_PROTOC_EXECUTABLE "${_gbe_protoc_program}" CACHE FILEPATH
                "Path to a host protoc executable" FORCE)
        endif()
    endif()
endif()
