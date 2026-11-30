include_guard(GLOBAL)

# ---------------------------------------------------------------------------
# Common target configuration
# ---------------------------------------------------------------------------
function(gbe_configure_common target)
    cmake_parse_arguments(ARG "WITH_CONTROLLER" "" "" ${ARGN})

    target_include_directories(${target} PRIVATE
        "${CMAKE_SOURCE_DIR}/dll"
        "${GBE_PROTO_GEN_DIR}"
        "${CMAKE_SOURCE_DIR}/libs"
        "${CMAKE_SOURCE_DIR}/libs/utfcpp"
        "${CMAKE_SOURCE_DIR}/helpers"
        "${CMAKE_SOURCE_DIR}/crash_printer"
        "${CMAKE_SOURCE_DIR}/sdk"
        "${CMAKE_SOURCE_DIR}/overlay_experimental"
    )

    target_compile_definitions(${target} PRIVATE
        "UTF_CPP_CPLUSPLUS=201703L"
        "CURL_STATICLIB"
        "EMU_BUILD_STRING=\"${GBE_BUILD_STRING}\""
        $<$<NOT:$<CONFIG:Debug>>:NDEBUG>
        $<$<NOT:$<CONFIG:Debug>>:EMU_RELEASE_BUILD>
        $<$<CONFIG:Debug>:DEBUG>
    )

    if(ARG_WITH_CONTROLLER)
        target_compile_definitions(${target} PRIVATE "CONTROLLER_SUPPORT")
    endif()

    if(WIN32)
        target_compile_definitions(${target} PRIVATE "_CRT_SECURE_NO_WARNINGS")
        if(MINGW)
            target_compile_definitions(${target} PRIVATE "_CRT_DECLARE_NONSTDC_NAMES")
        endif()
    else()
        target_compile_definitions(${target} PRIVATE "GNUC")
    endif()

    if(MSVC)
        target_compile_options(${target} PRIVATE
            /permissive-
            /DYNAMICBASE
            /bigobj
            /utf-8
            /Zc:char8_t-
            /EHsc
            /GL-
        )
        target_link_options(${target} PRIVATE
            /NOLOGO
            /emittoolversioninfo:no
        )
    else()
        target_compile_options(${target} PRIVATE
            -fno-jump-tables
            -Wno-switch
            $<$<COMPILE_LANGUAGE:CXX>:-fno-char8_t>
            $<$<COMPILE_LANGUAGE:CXX>:-fvisibility-inlines-hidden>
        )
        target_link_options(${target} PRIVATE "-Wl,--exclude-libs,ALL")
        if(MINGW)
            target_link_options(${target} PRIVATE "-static")
        endif()
    endif()
endfunction()

# Adds the third-party include directories. They are marked SYSTEM so that
# warnings from dependency headers do not pollute the project build output.
function(gbe_add_dependency_includes target)
    if(GBE_DEP_INCLUDE_DIRS)
        target_include_directories(${target} SYSTEM PRIVATE ${GBE_DEP_INCLUDE_DIRS})
    endif()
endfunction()

# ---------------------------------------------------------------------------
# Output locations
# ---------------------------------------------------------------------------
function(gbe_set_target_output target subdir)
    set(_dir "${GBE_OUTPUT_ROOT}/${GBE_CONFIG_DIR}/${subdir}")
    set_target_properties(${target} PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY "${_dir}"
        LIBRARY_OUTPUT_DIRECTORY "${_dir}"
        ARCHIVE_OUTPUT_DIRECTORY "${_dir}"
        PDB_OUTPUT_DIRECTORY "${_dir}"
        COMPILE_PDB_OUTPUT_DIRECTORY "${_dir}"
    )
endfunction()

function(gbe_set_target_name target name)
    set_target_properties(${target} PROPERTIES
        OUTPUT_NAME "${name}"
        PREFIX ""
    )
endfunction()

# ---------------------------------------------------------------------------
# Static dependency linking
# ---------------------------------------------------------------------------
function(gbe_link_static_libraries target)
    if(NOT ARGN)
        return()
    endif()

    if(CMAKE_VERSION VERSION_GREATER_EQUAL "3.24" AND NOT MSVC AND NOT APPLE)
        string(JOIN "," _gbe_link_group ${ARGN})
        target_link_libraries(${target} PRIVATE
            "$<LINK_GROUP:RESCAN,${_gbe_link_group}>")
    else()
        target_link_libraries(${target} PRIVATE ${ARGN})
    endif()
endfunction()

function(gbe_link_dependencies target)
    if(GBE_BUILD_DEPS AND TARGET gbe_deps)
        add_dependencies(${target} gbe_deps)
    endif()
    gbe_link_static_libraries(${target} ${GBE_DEP_LIBS})
endfunction()

function(gbe_link_overlay target)
    if(NOT GBE_BUILD_EXPERIMENTAL)
        return()
    endif()
    if(GBE_BUILD_DEPS AND TARGET gbe_deps)
        add_dependencies(${target} gbe_deps)
    endif()
    gbe_link_static_libraries(${target} ${GBE_OVERLAY_LIBS})
endfunction()

# ---------------------------------------------------------------------------
# Platform system libraries
# ---------------------------------------------------------------------------
function(gbe_add_linux_system_libs target)
    cmake_parse_arguments(ARG "WITH_X11" "" "" ${ARGN})
    target_link_libraries(${target} PRIVATE pthread dl m)

    # PortAudio's static archive may reference several host APIs. PortAudio
    # only enables the ones that were found at its configure time, so link the
    # corresponding system libraries when they are available here as well.
    # x86 builds use ALSA through dlopen so they do not need 32-bit libraries.
    if(NOT GBE_ARCH STREQUAL "x86")
        foreach(_gbe_audio_lib IN ITEMS asound pulse jack sndio)
            find_library(GBE_LIB_${_gbe_audio_lib} NAMES ${_gbe_audio_lib})
            if(GBE_LIB_${_gbe_audio_lib})
                target_link_libraries(${target} PRIVATE "${GBE_LIB_${_gbe_audio_lib}}")
            endif()
        endforeach()
    endif()

    if(ARG_WITH_X11)
        find_package(X11 REQUIRED)
        if(TARGET X11::X11)
            target_link_libraries(${target} PRIVATE X11::X11)
        else()
            target_link_libraries(${target} PRIVATE X11)
        endif()
    endif()
endfunction()

function(gbe_add_windows_system_libs target)
    cmake_parse_arguments(ARG "WITH_COMDLG32" "" "" ${ARGN})
    target_link_libraries(${target} PRIVATE
        Ws2_32
        Iphlpapi
        Wldap32
        Winmm
        Bcrypt
        Dbghelp
        ntdll
        Xinput
        Gdi32
        Dwmapi
        OpenGL32
        dxgi
        # PortAudio host APIs
        Ole32
        Uuid
        Dsound
        Setupapi
        Ksuser
        Avrt
    )
    if(ARG_WITH_COMDLG32)
        target_link_libraries(${target} PRIVATE Comdlg32)
    endif()
endfunction()

# ---------------------------------------------------------------------------
# Windows resources and post-build helpers
# ---------------------------------------------------------------------------
function(gbe_add_windows_resources target kind)
    if(NOT WIN32 OR NOT GBE_WIN_RESOURCES)
        return()
    endif()

    if(GBE_ARCH STREQUAL "x86")
        set(_arch "32")
    else()
        set(_arch "64")
    endif()

    set(_rc "${CMAKE_SOURCE_DIR}/resources/win/${kind}/${_arch}/resources.rc")
    if(EXISTS "${_rc}")
        target_sources(${target} PRIVATE "${_rc}")
    endif()
endfunction()

function(gbe_add_windows_post_build target)
    if(NOT WIN32)
        return()
    endif()

    if(GBE_WIN_DOS_STUB)
        if(GBE_ARCH STREQUAL "x86")
            set(_stub_arch "x32")
        else()
            set(_stub_arch "x64")
        endif()
        set(_stub "${CMAKE_SOURCE_DIR}/resources/win/file_dos_stub/file_dos_stub_${_stub_arch}.exe")
        if(EXISTS "${_stub}")
            add_custom_command(TARGET ${target} POST_BUILD
                COMMAND "${_stub}" "$<TARGET_FILE:${target}>"
                COMMENT "Patching DOS stub for $<TARGET_FILE_NAME:${target}>"
                VERBATIM)
        endif()
    endif()

    if(GBE_WIN_SIGN)
        set(_signer "${CMAKE_SOURCE_DIR}/third-party/build/win/cert/sign_helper.bat")
        if(EXISTS "${_signer}")
            add_custom_command(TARGET ${target} POST_BUILD
                COMMAND "${_signer}" "$<TARGET_FILE:${target}>"
                COMMENT "Signing $<TARGET_FILE_NAME:${target}>"
                VERBATIM)
        endif()
    endif()
endfunction()

function(gbe_add_test_run target working_dir)
    if(NOT GBE_RUN_TESTS_ON_BUILD)
        return()
    endif()
    if(CMAKE_CROSSCOMPILING)
        return()
    endif()
    if(NOT CMAKE_HOST_SYSTEM_NAME STREQUAL CMAKE_SYSTEM_NAME)
        return()
    endif()

    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND "$<TARGET_FILE:${target}>"
        WORKING_DIRECTORY "${working_dir}"
        COMMENT "Running ${target}"
        VERBATIM)
endfunction()
