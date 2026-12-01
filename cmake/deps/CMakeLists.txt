# ---------------------------------------------------------------------------
# Third-party dependency build
#
# This is a small ExternalProject super-build. It replaces the old
# legacy dependency builder and produces the same install layout:
#
#   <GBE_DEPS_ROOT>/<dep>/install<arch>/{include,lib,bin}
#   <GBE_DEPS_ROOT>/libssq/build<arch>/...
#
# Run it through the main project with -DGBE_BUILD_DEPS=ON, or build the
# "gbe_deps" target directly.
# ---------------------------------------------------------------------------
include(ExternalProject)

if(GBE_LIBUNWIND)
    find_program(GBE_MESON_EXECUTABLE NAMES meson)
    if(NOT GBE_MESON_EXECUTABLE)
        message(FATAL_ERROR
            "Meson was not found in PATH, but GBE_LIBUNWIND requires it to build libunwind.")
    endif()
endif()

set(_gbe_third_party_dir "${CMAKE_SOURCE_DIR}/third-party")
set(_gbe_deps_common_dir "${_gbe_third_party_dir}/deps/common")
set(_gbe_install_suffix "install${GBE_DEP_SUFFIX}")

file(MAKE_DIRECTORY "${GBE_DEPS_ROOT}")

# ---------------------------------------------------------------------------
# Extract source archives
# ---------------------------------------------------------------------------
function(gbe_extract_dependency name)
    if(EXISTS "${GBE_DEPS_ROOT}/${name}/CMakeLists.txt")
        return()
    endif()

    set(_archive "${_gbe_deps_common_dir}/${name}/${name}.tar.gz")
    if(NOT EXISTS "${_archive}")
        message(FATAL_ERROR
            "Dependency archive not found: ${_archive}\n"
            "Make sure the git submodules under third-party/deps/common are checked out.")
    endif()

    message(STATUS "Extracting dependency '${name}' from ${_archive}")
    file(ARCHIVE_EXTRACT INPUT "${_archive}" DESTINATION "${GBE_DEPS_ROOT}")
endfunction()

set(_gbe_required_deps
    libssq
    zlib
    curl
    protobuf
    mbedtls
)
if(GBE_WITH_VOICE)
    list(APPEND _gbe_required_deps opus portaudio)
endif()
if(GBE_WITH_SDL)
    list(APPEND _gbe_required_deps sdl)
endif()
if(GBE_WITH_OVERLAY AND GBE_BUILD_EXPERIMENTAL)
    list(APPEND _gbe_required_deps ingame_overlay)
endif()
if(GBE_LIBUNWIND)
    list(APPEND _gbe_required_deps libunwind)
endif()

foreach(_dep IN LISTS _gbe_required_deps)
    gbe_extract_dependency(${_dep})
endforeach()

# ---------------------------------------------------------------------------
# Common CMake arguments
# ---------------------------------------------------------------------------
set(GBE_DEP_CMAKE_ARGS
    "-DCMAKE_BUILD_TYPE=Release"
    "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
    "-DBUILD_SHARED_LIBS=OFF"
    "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded"
    "-DCMAKE_POLICY_DEFAULT_CMP0091=NEW"
    "-DCMAKE_CXX_STANDARD=17"
    "-DCMAKE_INSTALL_LIBDIR=lib"
    "-DCMAKE_INSTALL_BINDIR=bin"
    "-DCMAKE_INSTALL_INCLUDEDIR=include"
)

if(GBE_DEPS_TOOLCHAIN_FILE)
    list(APPEND GBE_DEP_CMAKE_ARGS
        "-DCMAKE_TOOLCHAIN_FILE=${GBE_DEPS_TOOLCHAIN_FILE}")
endif()

if(MSVC)
    list(APPEND GBE_DEP_CMAKE_ARGS
        "-DCMAKE_C_FLAGS=/MT"
        "-DCMAKE_CXX_FLAGS=/MT")
elseif(GBE_ARCH STREQUAL "x86")
    list(APPEND GBE_DEP_CMAKE_ARGS
        "-DCMAKE_C_FLAGS=-m32"
        "-DCMAKE_CXX_FLAGS=-m32"
        "-DCMAKE_EXE_LINKER_FLAGS=-m32"
        "-DCMAKE_SHARED_LINKER_FLAGS=-m32")
endif()

set(_gbe_ep_generator_args)
# ExternalProject requires CMAKE_GENERATOR to be explicit whenever a
# generator-specific option such as the Visual Studio platform is provided.
if(CMAKE_GENERATOR_PLATFORM OR CMAKE_GENERATOR_TOOLSET OR CMAKE_GENERATOR_INSTANCE)
    list(APPEND _gbe_ep_generator_args
        CMAKE_GENERATOR "${CMAKE_GENERATOR}")
endif()
if(CMAKE_GENERATOR_PLATFORM)
    list(APPEND _gbe_ep_generator_args
        CMAKE_GENERATOR_PLATFORM "${CMAKE_GENERATOR_PLATFORM}")
endif()
if(CMAKE_GENERATOR_TOOLSET)
    list(APPEND _gbe_ep_generator_args
        CMAKE_GENERATOR_TOOLSET "${CMAKE_GENERATOR_TOOLSET}")
endif()
if(CMAKE_GENERATOR_INSTANCE)
    list(APPEND _gbe_ep_generator_args
        CMAKE_GENERATOR_INSTANCE "${CMAKE_GENERATOR_INSTANCE}")
endif()

function(gbe_external_meson name)
    cmake_parse_arguments(ARG "" ""
        "SOURCE_DIR;BINARY_DIR;INSTALL_DIR;MESON_ARGS;DEPENDS" ${ARGN})

    if(NOT GBE_MESON_EXECUTABLE)
        message(FATAL_ERROR
            "gbe_external_meson(${name}): meson was not found in PATH")
    endif()

    set(_meson_setup_args
        setup
        "${ARG_BINARY_DIR}"
        "${ARG_SOURCE_DIR}"
        "--prefix=${ARG_INSTALL_DIR}"
        ${ARG_MESON_ARGS}
    )

    if(GBE_MESON_CROSS_FILE)
        list(APPEND _meson_setup_args
            "--cross-file=${GBE_MESON_CROSS_FILE}")
    elseif(CMAKE_CROSSCOMPILING)
        message(FATAL_ERROR
            "gbe_external_meson(${name}) cannot cross-compile without "
            "GBE_MESON_CROSS_FILE. Provide a Meson cross file or disable "
            "the dependency for this preset.")
    endif()

    ExternalProject_Add(${name}
        SOURCE_DIR "${ARG_SOURCE_DIR}"
        BINARY_DIR "${ARG_BINARY_DIR}"
        CONFIGURE_COMMAND
            "${GBE_MESON_EXECUTABLE}" ${_meson_setup_args}
        BUILD_COMMAND
            "${GBE_MESON_EXECUTABLE}" compile -C "<BINARY_DIR>"
        INSTALL_COMMAND
            "${GBE_MESON_EXECUTABLE}" install -C "<BINARY_DIR>" --no-rebuild
        UPDATE_COMMAND ""
        TEST_COMMAND ""
        BUILD_ALWAYS FALSE
        USES_TERMINAL_CONFIGURE TRUE
        USES_TERMINAL_BUILD TRUE
        USES_TERMINAL_INSTALL TRUE
        DEPENDS ${ARG_DEPENDS}
    )
endfunction()

function(gbe_external_cmake name)
    cmake_parse_arguments(ARG "NO_INSTALL" ""
        "SOURCE_DIR;BINARY_DIR;INSTALL_DIR;CMAKE_ARGS;DEPENDS" ${ARGN})

    if(ARG_NO_INSTALL)
        # Use a harmless command: an empty INSTALL_COMMAND would make
        # ExternalProject fall back to the project's default install target.
        set(_install_args
            INSTALL_COMMAND "${CMAKE_COMMAND}" -E echo
            "Skipping install for ${name}")
    else()
        list(APPEND ARG_CMAKE_ARGS "-DCMAKE_INSTALL_PREFIX=${ARG_INSTALL_DIR}")
        set(_install_args
            INSTALL_COMMAND
            "${CMAKE_COMMAND}" --install "<BINARY_DIR>" --config Release
            --prefix "${ARG_INSTALL_DIR}")
    endif()

    ExternalProject_Add(${name}
        SOURCE_DIR "${ARG_SOURCE_DIR}"
        BINARY_DIR "${ARG_BINARY_DIR}"
        ${_gbe_ep_generator_args}
        CMAKE_ARGS ${GBE_DEP_CMAKE_ARGS} ${ARG_CMAKE_ARGS}
        BUILD_COMMAND "${CMAKE_COMMAND}" --build "<BINARY_DIR>"
            --config Release --parallel
        ${_install_args}
        UPDATE_COMMAND ""
        TEST_COMMAND ""
        BUILD_ALWAYS FALSE
        USES_TERMINAL_CONFIGURE TRUE
        USES_TERMINAL_BUILD TRUE
        USES_TERMINAL_INSTALL TRUE
        DEPENDS ${ARG_DEPENDS}
    )
endfunction()

# ---------------------------------------------------------------------------
# Archive names used by the dependency configure steps
# ---------------------------------------------------------------------------
if(WIN32 AND MSVC)
    set(_gbe_zlib_file "zs.lib")
    set(_gbe_mbedcrypto_file "mbedcrypto.lib")
    set(_gbe_mbedtls_file "mbedtls.lib")
    set(_gbe_mbedx509_file "mbedx509.lib")
elseif(WIN32)
    set(_gbe_zlib_file "libzs.a")
    set(_gbe_mbedcrypto_file "libmbedcrypto.a")
    set(_gbe_mbedtls_file "libmbedtls.a")
    set(_gbe_mbedx509_file "libmbedx509.a")
else()
    set(_gbe_zlib_file "libz.a")
    set(_gbe_mbedcrypto_file "libmbedcrypto.a")
    set(_gbe_mbedtls_file "libmbedtls.a")
    set(_gbe_mbedx509_file "libmbedx509.a")
endif()

set(_gbe_zlib_install "${GBE_DEPS_ROOT}/zlib/${_gbe_install_suffix}")
set(_gbe_mbedtls_install "${GBE_DEPS_ROOT}/mbedtls/${_gbe_install_suffix}")
set(_gbe_curl_install "${GBE_DEPS_ROOT}/curl/${_gbe_install_suffix}")
set(_gbe_protobuf_install "${GBE_DEPS_ROOT}/protobuf/${_gbe_install_suffix}")
set(_gbe_opus_install "${GBE_DEPS_ROOT}/opus/${_gbe_install_suffix}")
set(_gbe_portaudio_install "${GBE_DEPS_ROOT}/portaudio/${_gbe_install_suffix}")
set(_gbe_sdl_install "${GBE_DEPS_ROOT}/sdl/${_gbe_install_suffix}")
set(_gbe_libunwind_install "${GBE_DEPS_ROOT}/libunwind/${_gbe_install_suffix}")

# ---------------------------------------------------------------------------
# libssq (does not install its static archive)
# ---------------------------------------------------------------------------
gbe_external_cmake(gbe_ssq
    SOURCE_DIR "${GBE_DEPS_ROOT}/libssq"
    BINARY_DIR "${GBE_DEPS_ROOT}/libssq/build${GBE_DEP_SUFFIX}"
    NO_INSTALL
)

# ---------------------------------------------------------------------------
# zlib
# ---------------------------------------------------------------------------
gbe_external_cmake(gbe_zlib
    SOURCE_DIR "${GBE_DEPS_ROOT}/zlib"
    BINARY_DIR "${GBE_DEPS_BUILD_DIR}/zlib"
    INSTALL_DIR "${_gbe_zlib_install}"
    CMAKE_ARGS
        "-DZLIB_BUILD_TESTING=OFF"
        "-DZLIB_BUILD_SHARED=OFF"
        "-DZLIB_BUILD_STATIC=ON"
)

# ---------------------------------------------------------------------------
# mbedTLS
# ---------------------------------------------------------------------------
set(_gbe_mbedtls_args
    "-DUSE_STATIC_MBEDTLS_LIBRARY=ON"
    "-DUSE_SHARED_MBEDTLS_LIBRARY=OFF"
    "-DENABLE_TESTING=OFF"
    "-DENABLE_PROGRAMS=OFF"
    "-DMBEDTLS_FATAL_WARNINGS=OFF"
)
if(MSVC)
    list(APPEND _gbe_mbedtls_args "-DMSVC_STATIC_RUNTIME=ON")
else()
    list(APPEND _gbe_mbedtls_args "-DLINK_WITH_PTHREAD=ON")
endif()

gbe_external_cmake(gbe_mbedtls
    SOURCE_DIR "${GBE_DEPS_ROOT}/mbedtls"
    BINARY_DIR "${GBE_DEPS_BUILD_DIR}/mbedtls"
    INSTALL_DIR "${_gbe_mbedtls_install}"
    CMAKE_ARGS ${_gbe_mbedtls_args}
)

# ---------------------------------------------------------------------------
# curl (static, mbedTLS + zlib)
# ---------------------------------------------------------------------------
set(_gbe_curl_args
    "-DBUILD_CURL_EXE=OFF"
    "-DBUILD_STATIC_CURL=OFF"
    "-DBUILD_SHARED_LIBS=OFF"
    "-DBUILD_STATIC_LIBS=ON"
    "-DBUILD_MISC_DOCS=OFF"
    "-DBUILD_TESTING=OFF"
    "-DBUILD_LIBCURL_DOCS=OFF"
    "-DENABLE_CURL_MANUAL=OFF"
    "-DCURL_USE_OPENSSL=OFF"
    "-DCURL_ZLIB=ON"
    "-DCURL_USE_MBEDTLS=ON"
    "-DCURL_CA_FALLBACK=OFF"
    "-DCURL_USE_LIBSSH2=OFF"
    "-DCURL_USE_LIBPSL=OFF"
    "-DUSE_LIBIDN2=OFF"
    "-DCURL_DISABLE_LDAP=ON"
    "-DUSE_NGHTTP2=OFF"
    "-DCURL_BROTLI=OFF"
    "-DCURL_ZSTD=OFF"
    "-DZLIB_USE_STATIC_LIBS=ON"
    "-DZLIB_ROOT=${_gbe_zlib_install}"
    "-DZLIB_INCLUDE_DIR=${_gbe_zlib_install}/include"
    "-DZLIB_LIBRARY=${_gbe_zlib_install}/lib/${_gbe_zlib_file}"
    "-DZLIB_LIBRARY_RELEASE=${_gbe_zlib_install}/lib/${_gbe_zlib_file}"
    "-DMBEDTLS_INCLUDE_DIRS=${_gbe_mbedtls_install}/include"
    "-DMBEDTLS_LIBRARY=${_gbe_mbedtls_install}/lib/${_gbe_mbedtls_file}"
    "-DMBEDCRYPTO_LIBRARY=${_gbe_mbedtls_install}/lib/${_gbe_mbedcrypto_file}"
    "-DMBEDX509_LIBRARY=${_gbe_mbedtls_install}/lib/${_gbe_mbedx509_file}"
)
if(MSVC)
    list(APPEND _gbe_curl_args
        "-DCURL_STATIC_CRT=ON"
        "-DENABLE_UNICODE=ON")
endif()

gbe_external_cmake(gbe_curl
    SOURCE_DIR "${GBE_DEPS_ROOT}/curl"
    BINARY_DIR "${GBE_DEPS_BUILD_DIR}/curl"
    INSTALL_DIR "${_gbe_curl_install}"
    CMAKE_ARGS ${_gbe_curl_args}
    DEPENDS gbe_zlib gbe_mbedtls
)

# ---------------------------------------------------------------------------
# protobuf (fetches Abseil at configure time, same as the previous build)
# ---------------------------------------------------------------------------
set(_gbe_protobuf_args
    "-DABSL_PROPAGATE_CXX_STD=ON"
    "-Dprotobuf_BUILD_PROTOBUF_BINARIES=ON"
    "-Dprotobuf_BUILD_PROTOC_BINARIES=ON"
    "-Dprotobuf_BUILD_LIBPROTOC=ON"
    "-Dprotobuf_BUILD_LIBUPB=ON"
    "-Dprotobuf_BUILD_TESTS=OFF"
    "-Dprotobuf_BUILD_EXAMPLES=OFF"
    "-Dprotobuf_DISABLE_RTTI=ON"
    "-Dprotobuf_BUILD_CONFORMANCE=OFF"
    "-Dprotobuf_BUILD_SHARED_LIBS=OFF"
    "-Dprotobuf_WITH_ZLIB=ON"
    "-Dprotobuf_FORCE_FETCH_DEPENDENCIES=ON"
    "-DZLIB_USE_STATIC_LIBS=ON"
    "-DZLIB_ROOT=${_gbe_zlib_install}"
    "-DZLIB_INCLUDE_DIR=${_gbe_zlib_install}/include"
    "-DZLIB_LIBRARY=${_gbe_zlib_install}/lib/${_gbe_zlib_file}"
    "-DZLIB_LIBRARY_RELEASE=${_gbe_zlib_install}/lib/${_gbe_zlib_file}"
)
if(NOT GBE_BUILD_TARGET_PROTOC)
    list(APPEND _gbe_protobuf_args
        "-Dprotobuf_BUILD_PROTOC_BINARIES=OFF"
        "-Dprotobuf_BUILD_LIBPROTOC=OFF")
endif()
if(WIN32 AND MINGW)
    list(APPEND _gbe_protobuf_args "-Dprotobuf_MSVC_STATIC_RUNTIME=ON")
endif()

gbe_external_cmake(gbe_protobuf
    SOURCE_DIR "${GBE_DEPS_ROOT}/protobuf"
    BINARY_DIR "${GBE_DEPS_BUILD_DIR}/protobuf"
    INSTALL_DIR "${_gbe_protobuf_install}"
    CMAKE_ARGS ${_gbe_protobuf_args}
    DEPENDS gbe_zlib
)

# ---------------------------------------------------------------------------
# libunwind (Meson)
# ---------------------------------------------------------------------------
if(GBE_LIBUNWIND)
    set(_gbe_libunwind_args
        "--buildtype=release"
        "--default-library=static"
        "--libdir=lib"
        "--includedir=include"
        "-Dcoredump=disabled"
        "-Dptrace=disabled"
        "-Dsetjmp=disabled"
        "-Ddocumentation=disabled"
        "-Dminidebuginfo=disabled"
        "-Dzlibdebuginfo=disabled"
    )
    if(MSVC)
        list(APPEND _gbe_libunwind_args "-Db_vscrt=mt")
    endif()

    gbe_external_meson(gbe_libunwind
        SOURCE_DIR "${GBE_DEPS_ROOT}/libunwind"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/libunwind"
        INSTALL_DIR "${_gbe_libunwind_install}"
        MESON_ARGS ${_gbe_libunwind_args}
    )
endif()

# ---------------------------------------------------------------------------
# opus
# ---------------------------------------------------------------------------
if(GBE_WITH_VOICE)
    gbe_external_cmake(gbe_opus
        SOURCE_DIR "${GBE_DEPS_ROOT}/opus"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/opus"
        INSTALL_DIR "${_gbe_opus_install}"
        CMAKE_ARGS
            "-DOPUS_BUILD_SHARED_LIBRARY=OFF"
            "-DOPUS_BUILD_TESTING=OFF"
            "-DOPUS_BUILD_PROGRAMS=OFF"
            "-DOPUS_CUSTOM_MODES=OFF"
            "-DOPUS_STATIC_RUNTIME=ON"
    )
endif()

# ---------------------------------------------------------------------------
# PortAudio
# ---------------------------------------------------------------------------
set(_gbe_portaudio_args
    "-DPA_BUILD_SHARED_LIBS=OFF"
    "-DPA_BUILD_TESTS=OFF"
    "-DPA_BUILD_EXAMPLES=OFF"
    "-DPA_ENABLE_DEBUG_OUTPUT=OFF"
    "-DPA_USE_SKELETON=OFF"
    "-DPA_USE_ASIO=OFF"
    "-DPA_USE_DS=ON"
    "-DPA_USE_WMME=ON"
    "-DPA_USE_WASAPI=ON"
    "-DPA_USE_WDMKS=ON"
    "-DPA_USE_WDMKS_DEVICE_INFO=ON"
    "-DPA_ALSA_DYNAMIC=OFF"
)
if(GBE_ARCH STREQUAL "x86")
    # 32-bit development packages for PulseAudio/JACK/sndio are not available
    # on every distribution. Keep ALSA, loaded dynamically, for x86 builds.
    list(APPEND _gbe_portaudio_args
        "-DPA_USE_JACK=OFF"
        "-DPA_USE_PULSEAUDIO=OFF"
        "-DPA_USE_SNDIO=OFF"
        "-DPA_ALSA_DYNAMIC=ON"
    )
endif()

if(GBE_WITH_VOICE)
    gbe_external_cmake(gbe_portaudio
        SOURCE_DIR "${GBE_DEPS_ROOT}/portaudio"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/portaudio"
        INSTALL_DIR "${_gbe_portaudio_install}"
        CMAKE_ARGS ${_gbe_portaudio_args}
    )
endif()

# ---------------------------------------------------------------------------
# SDL3
# ---------------------------------------------------------------------------
if(GBE_WITH_SDL)
    gbe_external_cmake(gbe_sdl
        SOURCE_DIR "${GBE_DEPS_ROOT}/sdl"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/sdl"
        INSTALL_DIR "${_gbe_sdl_install}"
        CMAKE_ARGS
            "-DSDL_SHARED=OFF"
            "-DSDL_STATIC=ON"
            "-DSDL_TESTS=OFF"
            "-DSDL_EXAMPLES=OFF"
            "-DSDL_INSTALL_TESTS=OFF"
            "-DSDL_AUDIO=OFF"
            "-DSDL_VIDEO=OFF"
            "-DSDL_HIDAPI=OFF"
            "-DSDL_SENSOR=OFF"
            "-DSDL_DIALOG=OFF"
            "-DSDL_TRAY=OFF"
            "-DSDL_UNIX_CONSOLE_BUILD=ON"
    )
endif()

# ---------------------------------------------------------------------------
# In-game overlay
# ---------------------------------------------------------------------------
if(GBE_WITH_OVERLAY AND GBE_BUILD_EXPERIMENTAL)
    set(_gbe_overlay_source "${GBE_DEPS_ROOT}/ingame_overlay")
    set(_gbe_overlay_imgui_cfg "${_gbe_overlay_source}/imconfig.imcfg")
    file(WRITE "${_gbe_overlay_imgui_cfg}"
        "#pragma once\n#define ImTextureID ImU64\n")

    set(_gbe_overlay_fixes)
    if(WIN32 AND MINGW)
        list(APPEND _gbe_overlay_fixes
            "-DCMAKE_CXX_FLAGS=-include sys/stat.h -fpermissive")
    endif()

    gbe_external_cmake(gbe_overlay_system
        SOURCE_DIR "${_gbe_overlay_source}/deps/System"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/ingame_overlay_system"
        INSTALL_DIR "${_gbe_overlay_source}/deps/System/${_gbe_install_suffix}"
        CMAKE_ARGS
            "-DSYSTEM_BUILD_TESTS=OFF"
            "-DSYSTEM_DYNAMIC_RUNTIME=OFF"
    )

    gbe_external_cmake(gbe_overlay_mini_detour
        SOURCE_DIR "${_gbe_overlay_source}/deps/mini_detour"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/ingame_overlay_mini_detour"
        INSTALL_DIR "${_gbe_overlay_source}/deps/mini_detour/${_gbe_install_suffix}"
        CMAKE_ARGS
            "-DMINIDETOUR_BUILD_TESTS=OFF"
            "-DMINIDETOUR_DYNAMIC_RUNTIME=OFF"
    )

    gbe_external_cmake(gbe_ingame_overlay
        SOURCE_DIR "${_gbe_overlay_source}"
        BINARY_DIR "${GBE_DEPS_BUILD_DIR}/ingame_overlay"
        INSTALL_DIR "${_gbe_overlay_source}/${_gbe_install_suffix}"
        CMAKE_ARGS
            "-DIMGUI_USER_CONFIG=${_gbe_overlay_imgui_cfg}"
            "-DINGAMEOVERLAY_USE_SYSTEM_LIBRARIES=OFF"
            "-DINGAMEOVERLAY_USE_SPDLOG=OFF"
            "-DINGAMEOVERLAY_BUILD_TESTS=OFF"
            "-DINGAMEOVERLAY_DYNAMIC_RUNTIME=OFF"
            ${_gbe_overlay_fixes}
        DEPENDS gbe_overlay_system gbe_overlay_mini_detour
    )
endif()

# ---------------------------------------------------------------------------
# Aggregate target
# ---------------------------------------------------------------------------
add_custom_target(gbe_deps)
add_dependencies(gbe_deps gbe_ssq gbe_zlib gbe_mbedtls gbe_curl gbe_protobuf)
if(GBE_LIBUNWIND)
    add_dependencies(gbe_deps gbe_libunwind)
endif()
if(GBE_WITH_VOICE)
    add_dependencies(gbe_deps gbe_opus gbe_portaudio)
endif()
if(GBE_WITH_SDL)
    add_dependencies(gbe_deps gbe_sdl)
endif()
if(GBE_WITH_OVERLAY AND GBE_BUILD_EXPERIMENTAL)
    add_dependencies(gbe_deps gbe_ingame_overlay)
endif()
