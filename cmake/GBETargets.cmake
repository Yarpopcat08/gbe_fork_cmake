include_guard(GLOBAL)

# ---------------------------------------------------------------------------
# Source groups
# ---------------------------------------------------------------------------
file(GLOB GBE_DLL_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_SOURCE_DIR}/dll/*.cpp")

file(GLOB_RECURSE GBE_LIB_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_SOURCE_DIR}/libs/*.c"
    "${CMAKE_SOURCE_DIR}/libs/*.cpp"
    "${CMAKE_SOURCE_DIR}/libs/*.cc")

if(NOT GBE_WITH_GAMEPAD)
    list(FILTER GBE_LIB_SOURCES EXCLUDE REGEX "/libs/gamepad/")
endif()

if(NOT GBE_WITH_VOICE)
    list(FILTER GBE_DLL_SOURCES EXCLUDE REGEX "/dll/voicechat\\.cpp$")
    list(APPEND GBE_DLL_SOURCES "${CMAKE_SOURCE_DIR}/dll/voicechat_stub.cpp")
endif()

file(GLOB_RECURSE GBE_DETOUR_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_SOURCE_DIR}/libs/detours/*.cpp"
    "${CMAKE_SOURCE_DIR}/libs/detours/*.cc")

set(GBE_OVERLAY_SOURCES)
if(GBE_WITH_OVERLAY)
    file(GLOB_RECURSE GBE_OVERLAY_SOURCES CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/overlay_experimental/*.cpp")
endif()

set(GBE_HELPER_SOURCES
    "${CMAKE_SOURCE_DIR}/helpers/common_helpers.cpp"
    "${CMAKE_SOURCE_DIR}/helpers/dbg_log.cpp"
)
set(GBE_HELPER_PE_SOURCES
    "${CMAKE_SOURCE_DIR}/helpers/pe_helpers.cpp"
)

set(GBE_CRASH_SOURCE "${CMAKE_SOURCE_DIR}/crash_printer/${GBE_OS_DIR}.cpp")
set(GBE_COMMON_SOURCES
    ${GBE_DLL_SOURCES}
    ${GBE_LIB_SOURCES}
    ${GBE_HELPER_SOURCES}
    "${GBE_CRASH_SOURCE}"
    ${GBE_PROTO_GENERATED_SOURCES}
)

if(ANDROID)
    list(APPEND GBE_COMMON_SOURCES
        "${CMAKE_SOURCE_DIR}/crash_printer/libexecinfo_stub.c")
endif()

set(GBE_COMMON_SOURCES_NO_DETOURS ${GBE_COMMON_SOURCES})
list(FILTER GBE_COMMON_SOURCES_NO_DETOURS EXCLUDE REGEX "/libs/detours/")

# MinGW needs intsafe.h for Detours' creatwth.cpp, but only for that file.
if(WIN32 AND MINGW)
    set_source_files_properties(
        "${CMAKE_SOURCE_DIR}/libs/detours/creatwth.cpp"
        PROPERTIES COMPILE_OPTIONS "-include;intsafe.h")
endif()

# ---------------------------------------------------------------------------
# Native target names
# ---------------------------------------------------------------------------
if(WIN32)
    if(GBE_ARCH STREQUAL "x86")
        set(GBE_STEAM_API_NAME "steam_api")
        set(GBE_STEAMCLIENT_NAME "steamclient")
        set(GBE_GAMEOVERLAY_NAME "GameOverlayRenderer")
        set(GBE_LOADER_STUB_NAME "steamclient")
    elseif(GBE_ARCH STREQUAL "arm64")
        set(GBE_STEAM_API_NAME "steam_apiARM")
        set(GBE_STEAMCLIENT_NAME "steamclientARM")
        set(GBE_GAMEOVERLAY_NAME "GameOverlayRendererARM")
        set(GBE_LOADER_STUB_NAME "steamclientARM")
    else()
        set(GBE_STEAM_API_NAME "steam_api64")
        set(GBE_STEAMCLIENT_NAME "steamclient64")
        set(GBE_GAMEOVERLAY_NAME "GameOverlayRenderer64")
        set(GBE_LOADER_STUB_NAME "steamclient64")
    endif()
else()
    set(GBE_STEAM_API_NAME "libsteam_api")
    set(GBE_STEAMCLIENT_NAME "steamclient")
    set(GBE_GAMEOVERLAY_NAME "gameoverlayrenderer")
    set(GBE_LOADER_STUB_NAME "")
endif()

set(GBE_LOBBY_NAME "lobby_connect_${GBE_PLATFORM_NAME}")
set(GBE_INTERFACES_NAME "generate_interfaces_${GBE_PLATFORM_NAME}")
set(GBE_STEAMNETWORKING_NAME "libsteamnetworkingsockets")
set(GBE_STEAM_OLD_NAME "Steam")
set(GBE_EXTRA_NAME "steamclient_extra_${GBE_PLATFORM_NAME}")
set(GBE_LOADER_NAME "steamclient_loader_${GBE_PLATFORM_NAME}")
set(GBE_DOS_STUB_NAME "file_dos_stub_${GBE_PLATFORM_NAME}")
set(GBE_TEST_CRASH_NAME "test_crash_printer_${GBE_PLATFORM_NAME}")
set(GBE_TEST_CRASH_SA_HANDLER_NAME "test_crash_printer_sa_handler_${GBE_PLATFORM_NAME}")
set(GBE_TEST_CRASH_SA_SIGACTION_NAME "test_crash_printer_sa_sigaction_${GBE_PLATFORM_NAME}")
set(GBE_TEST_GAMEPAD_NAME "test_gamepad_linux_${GBE_PLATFORM_NAME}")

# ---------------------------------------------------------------------------
# Shared target setup
# ---------------------------------------------------------------------------
function(gbe_prepare_target target)
    gbe_configure_common(${target} ${ARGN})
    gbe_add_dependency_includes(${target})
    gbe_strip_target(${target})
endfunction()

# ---------------------------------------------------------------------------
# api_regular
# ---------------------------------------------------------------------------
set(_gbe_sources ${GBE_COMMON_SOURCES_NO_DETOURS})
if(WIN32 OR ANDROID)
    list(FILTER _gbe_sources EXCLUDE REGEX "/dll/wrap\\.cpp$")
endif()

add_library(api_regular SHARED ${_gbe_sources})
gbe_prepare_target(api_regular WITH_CONTROLLER)
gbe_set_target_name(api_regular "${GBE_STEAM_API_NAME}")
gbe_set_target_output(api_regular "regular/${GBE_PLATFORM_NAME}")
gbe_add_windows_resources(api_regular api)

gbe_link_dependencies(api_regular)
if(WIN32)
    gbe_add_windows_system_libs(api_regular)
else()
    gbe_add_linux_system_libs(api_regular)
endif()
gbe_add_windows_post_build(api_regular)

# ---------------------------------------------------------------------------
# api_experimental
# ---------------------------------------------------------------------------
if(GBE_BUILD_EXPERIMENTAL)
    set(_gbe_sources ${GBE_COMMON_SOURCES})
    if(GBE_WITH_OVERLAY)
        list(APPEND _gbe_sources ${GBE_OVERLAY_SOURCES})
    endif()
    list(FILTER _gbe_sources EXCLUDE REGEX "/libs/detours/uimports\\.cc$")
    if(WIN32)
        list(FILTER _gbe_sources EXCLUDE REGEX "/dll/wrap\\.cpp$")
    else()
        list(FILTER _gbe_sources EXCLUDE REGEX "/libs/detours/")
    endif()

    add_library(api_experimental SHARED ${_gbe_sources})
    gbe_prepare_target(api_experimental WITH_CONTROLLER)
    target_compile_definitions(api_experimental PRIVATE
        "EMU_EXPERIMENTAL_BUILD"
    )
    if(GBE_WITH_OVERLAY)
        target_compile_definitions(api_experimental PRIVATE
            "EMU_OVERLAY"
            "ImTextureID=ImU64"
        )
    endif()
    gbe_set_target_name(api_experimental "${GBE_STEAM_API_NAME}")
    gbe_set_target_output(api_experimental "experimental/${GBE_PLATFORM_NAME}")
    gbe_add_windows_resources(api_experimental api)

    gbe_link_dependencies(api_experimental)
    gbe_link_overlay(api_experimental)
    if(WIN32)
        gbe_add_windows_system_libs(api_experimental)
    else()
        gbe_add_linux_system_libs(api_experimental WITH_X11)
    endif()
    gbe_add_windows_post_build(api_experimental)
endif()

# ---------------------------------------------------------------------------
# steamclient_experimental
# ---------------------------------------------------------------------------
if(GBE_BUILD_EXPERIMENTAL)
    set(_gbe_sources ${GBE_COMMON_SOURCES})
    if(GBE_WITH_OVERLAY)
        list(APPEND _gbe_sources ${GBE_OVERLAY_SOURCES})
    endif()
    list(FILTER _gbe_sources EXCLUDE REGEX "/libs/detours/uimports\\.cc$")
    list(FILTER _gbe_sources EXCLUDE REGEX "/dll/flat\\.cpp$")
    if(WIN32)
        list(FILTER _gbe_sources EXCLUDE REGEX "/dll/wrap\\.cpp$")
    else()
        list(FILTER _gbe_sources EXCLUDE REGEX "/libs/detours/")
    endif()

    add_library(steamclient_experimental SHARED ${_gbe_sources})
    gbe_prepare_target(steamclient_experimental WITH_CONTROLLER)
    target_compile_definitions(steamclient_experimental PRIVATE
        "STEAMCLIENT_DLL"
        "EMU_EXPERIMENTAL_BUILD"
    )
    if(GBE_WITH_OVERLAY)
        target_compile_definitions(steamclient_experimental PRIVATE
            "EMU_OVERLAY"
            "ImTextureID=ImU64"
        )
    endif()
    gbe_set_target_name(steamclient_experimental "${GBE_STEAMCLIENT_NAME}")
    if(WIN32)
        gbe_set_target_output(steamclient_experimental "steamclient_experimental")
    else()
        gbe_set_target_output(steamclient_experimental "experimental/${GBE_PLATFORM_NAME}")
    endif()
    gbe_add_windows_resources(steamclient_experimental client)

    gbe_link_dependencies(steamclient_experimental)
    gbe_link_overlay(steamclient_experimental)
    if(WIN32)
        gbe_add_windows_system_libs(steamclient_experimental)
    else()
        gbe_add_linux_system_libs(steamclient_experimental)
    endif()
    gbe_add_windows_post_build(steamclient_experimental)
endif()

# ---------------------------------------------------------------------------
# tool_lobby_connect
# ---------------------------------------------------------------------------
if(GBE_BUILD_TOOLS)
    set(_gbe_sources
        ${GBE_COMMON_SOURCES}
        "${CMAKE_SOURCE_DIR}/tools/lobby_connect/lobby_connect.cpp"
    )
    list(FILTER _gbe_sources EXCLUDE REGEX "/libs/gamepad/")
    list(FILTER _gbe_sources EXCLUDE REGEX "/libs/detours/")
    list(FILTER _gbe_sources EXCLUDE REGEX "/dll/flat\\.cpp$")

    add_executable(tool_lobby_connect ${_gbe_sources})
    gbe_prepare_target(tool_lobby_connect)
    target_compile_definitions(tool_lobby_connect PRIVATE
        "NO_DISK_WRITES"
        "LOBBY_CONNECT"
    )
    gbe_set_target_name(tool_lobby_connect "${GBE_LOBBY_NAME}")
    gbe_set_target_output(tool_lobby_connect "tools/lobby_connect")
    gbe_add_windows_resources(tool_lobby_connect launcher)

    gbe_link_dependencies(tool_lobby_connect)
    if(WIN32)
        gbe_add_windows_system_libs(tool_lobby_connect WITH_COMDLG32)
    else()
        gbe_add_linux_system_libs(tool_lobby_connect)
    endif()
    gbe_add_windows_post_build(tool_lobby_connect)
endif()

# ---------------------------------------------------------------------------
# tool_generate_interfaces
# ---------------------------------------------------------------------------
if(GBE_BUILD_TOOLS)
    add_executable(tool_generate_interfaces
        "${CMAKE_SOURCE_DIR}/tools/generate_interfaces/generate_interfaces.cpp"
        "${CMAKE_SOURCE_DIR}/helpers/common_helpers.cpp"
    )
    gbe_prepare_target(tool_generate_interfaces WITH_CONTROLLER)
    gbe_set_target_name(tool_generate_interfaces "${GBE_INTERFACES_NAME}")
    gbe_set_target_output(tool_generate_interfaces "tools/generate_interfaces")
    gbe_add_windows_post_build(tool_generate_interfaces)
endif()

# ---------------------------------------------------------------------------
# lib_steamnetworkingsockets
# ---------------------------------------------------------------------------
add_library(lib_steamnetworkingsockets SHARED
    "${CMAKE_SOURCE_DIR}/networking_sockets_lib/steamnetworkingsockets.cpp"
    ${GBE_HELPER_SOURCES}
)
gbe_prepare_target(lib_steamnetworkingsockets WITH_CONTROLLER)
gbe_set_target_name(lib_steamnetworkingsockets "${GBE_STEAMNETWORKING_NAME}")
gbe_set_target_output(lib_steamnetworkingsockets "steamnetworkingsockets/${GBE_PLATFORM_NAME}")
gbe_add_windows_post_build(lib_steamnetworkingsockets)

# ---------------------------------------------------------------------------
# lib_game_overlay_renderer
# ---------------------------------------------------------------------------
if(GBE_WITH_OVERLAY)
    file(GLOB GBE_OVERLAY_RENDERER_SOURCES CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/game_overlay_renderer_lib/*.cpp")

    add_library(lib_game_overlay_renderer SHARED ${GBE_OVERLAY_RENDERER_SOURCES})
    gbe_prepare_target(lib_game_overlay_renderer WITH_CONTROLLER)
    gbe_set_target_name(lib_game_overlay_renderer "${GBE_GAMEOVERLAY_NAME}")
    if(WIN32)
        gbe_set_target_output(lib_game_overlay_renderer "steamclient_experimental")
    else()
        gbe_set_target_output(lib_game_overlay_renderer "gameoverlayrenderer/${GBE_PLATFORM_NAME}")
    endif()
    gbe_add_windows_resources(lib_game_overlay_renderer game_overlay_renderer)
    add_dependencies(lib_game_overlay_renderer gbe_proto_gen)
    gbe_add_windows_post_build(lib_game_overlay_renderer)
endif()

# ---------------------------------------------------------------------------
# Windows-only targets
# ---------------------------------------------------------------------------
if(WIN32)
    # steamclient_experimental_stub
    add_library(steamclient_experimental_stub SHARED
        "${CMAKE_SOURCE_DIR}/steamclient/steamclient.cpp"
    )
    gbe_prepare_target(steamclient_experimental_stub WITH_CONTROLLER)
    gbe_set_target_name(steamclient_experimental_stub "${GBE_LOADER_STUB_NAME}")
    gbe_set_target_output(steamclient_experimental_stub "experimental/${GBE_PLATFORM_NAME}")
    gbe_add_windows_resources(steamclient_experimental_stub client)
    gbe_add_windows_post_build(steamclient_experimental_stub)

    # steamclient_experimental_extra
    file(GLOB_RECURSE _gbe_extra_sources CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/tools/steamclient_loader/win/extra_protection/*.cpp")
    list(APPEND _gbe_extra_sources
        ${GBE_HELPER_SOURCES}
        ${GBE_HELPER_PE_SOURCES})
    list(APPEND _gbe_extra_sources ${GBE_DETOUR_SOURCES})
    list(FILTER _gbe_extra_sources EXCLUDE REGEX "/libs/detours/uimports\\.cc$")

    add_library(steamclient_experimental_extra SHARED ${_gbe_extra_sources})
    gbe_prepare_target(steamclient_experimental_extra WITH_CONTROLLER)
    gbe_set_target_name(steamclient_experimental_extra "${GBE_EXTRA_NAME}")
    gbe_set_target_output(steamclient_experimental_extra "steamclient_experimental/extra_dlls")
    gbe_add_windows_resources(steamclient_experimental_extra client)
    gbe_add_windows_post_build(steamclient_experimental_extra)

    # lib_steam_old (32-bit only)
    if(GBE_ARCH STREQUAL "x86")
        file(GLOB _gbe_steam_old_sources CONFIGURE_DEPENDS
            "${CMAKE_SOURCE_DIR}/steam_old_lib/*.cpp")
        list(APPEND _gbe_steam_old_sources
            ${GBE_HELPER_SOURCES}
            ${GBE_DETOUR_SOURCES})
        list(FILTER _gbe_steam_old_sources EXCLUDE REGEX "/libs/detours/uimports\\.cc$")

        add_library(lib_steam_old SHARED ${_gbe_steam_old_sources})
        gbe_prepare_target(lib_steam_old WITH_CONTROLLER)
        gbe_set_target_name(lib_steam_old "${GBE_STEAM_OLD_NAME}")
        gbe_set_target_output(lib_steam_old "steam_old_lib")
        target_sources(lib_steam_old PRIVATE
            "${CMAKE_SOURCE_DIR}/resources/win/api/32/resources.rc")
        target_link_libraries(lib_steam_old PRIVATE ${GBE_WIN_WS2_32})
        gbe_add_windows_post_build(lib_steam_old)
    endif()

    # steamclient_experimental_loader
    file(GLOB _gbe_loader_sources CONFIGURE_DEPENDS
        "${CMAKE_SOURCE_DIR}/tools/steamclient_loader/win/*.cpp")
    list(APPEND _gbe_loader_sources
        ${GBE_HELPER_SOURCES}
        ${GBE_HELPER_PE_SOURCES}
        "${CMAKE_SOURCE_DIR}/libs/simpleini/ConvertUTF.c")

    add_executable(steamclient_experimental_loader WIN32 ${_gbe_loader_sources})
    gbe_prepare_target(steamclient_experimental_loader WITH_CONTROLLER)
    gbe_set_target_name(steamclient_experimental_loader "${GBE_LOADER_NAME}")
    gbe_set_target_output(steamclient_experimental_loader "steamclient_experimental")
    gbe_add_windows_resources(steamclient_experimental_loader launcher)
    target_link_libraries(steamclient_experimental_loader PRIVATE ${GBE_WIN_USER32})
    if(MINGW)
        target_link_options(steamclient_experimental_loader PRIVATE "-municode")
    endif()
    add_custom_command(TARGET steamclient_experimental_loader POST_BUILD
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "${CMAKE_SOURCE_DIR}/tools/steamclient_loader/win/ColdClientLoader.ini"
            "$<TARGET_FILE_DIR:steamclient_experimental_loader>/ColdClientLoader.ini"
        COMMENT "Copying ColdClientLoader.ini"
        VERBATIM)
    gbe_add_windows_post_build(steamclient_experimental_loader)

    # tool_file_dos_stub_changer
    add_executable(tool_file_dos_stub_changer
        "${CMAKE_SOURCE_DIR}/resources/win/file_dos_stub/file_dos_stub.cpp"
        ${GBE_HELPER_SOURCES}
        ${GBE_HELPER_PE_SOURCES}
    )
    gbe_prepare_target(tool_file_dos_stub_changer WITH_CONTROLLER)
    gbe_set_target_name(tool_file_dos_stub_changer "${GBE_DOS_STUB_NAME}")
    gbe_set_target_output(tool_file_dos_stub_changer "file_dos_stub_changer")
    gbe_add_windows_post_build(tool_file_dos_stub_changer)

    # test_crash_printer
    if(GBE_BUILD_TESTS)
        add_executable(test_crash_printer
            "${CMAKE_SOURCE_DIR}/crash_printer/win.cpp"
            ${GBE_HELPER_SOURCES}
            "${CMAKE_SOURCE_DIR}/crash_printer/tests/test_win.cpp"
        )
        gbe_prepare_target(test_crash_printer WITH_CONTROLLER)
        gbe_set_target_name(test_crash_printer "${GBE_TEST_CRASH_NAME}")
        gbe_set_target_output(test_crash_printer "tests/crash_printer")
        target_link_libraries(test_crash_printer PRIVATE ${GBE_WIN_DBGHELP})
        gbe_add_windows_post_build(test_crash_printer)
        gbe_add_test_run(test_crash_printer
            "${GBE_OUTPUT_ROOT}/${GBE_CONFIG_DIR}/tests/crash_printer")
    endif()
endif()

# ---------------------------------------------------------------------------
# Linux-only targets
# ---------------------------------------------------------------------------
if(NOT WIN32)
    # steamclient_regular
    set(_gbe_sources ${GBE_COMMON_SOURCES_NO_DETOURS})
    list(FILTER _gbe_sources EXCLUDE REGEX "/dll/flat\\.cpp$")
    if(ANDROID)
        list(FILTER _gbe_sources EXCLUDE REGEX "/dll/wrap\\.cpp$")
    endif()

    add_library(steamclient_regular SHARED ${_gbe_sources})
    gbe_prepare_target(steamclient_regular WITH_CONTROLLER)
    target_compile_definitions(steamclient_regular PRIVATE "STEAMCLIENT_DLL")
    gbe_set_target_name(steamclient_regular "${GBE_STEAMCLIENT_NAME}")
    gbe_set_target_output(steamclient_regular "regular/${GBE_PLATFORM_NAME}")

    gbe_link_dependencies(steamclient_regular)
    gbe_add_linux_system_libs(steamclient_regular)

    if(GBE_BUILD_TESTS)
        add_executable(test_crash_printer_sa_handler
            "${CMAKE_SOURCE_DIR}/crash_printer/linux.cpp"
            ${GBE_HELPER_SOURCES}
            "${CMAKE_SOURCE_DIR}/crash_printer/tests/test_linux_sa_handler.cpp"
        )
        gbe_prepare_target(test_crash_printer_sa_handler WITH_CONTROLLER)
        gbe_set_target_name(test_crash_printer_sa_handler "${GBE_TEST_CRASH_SA_HANDLER_NAME}")
        gbe_set_target_output(test_crash_printer_sa_handler "tests/crash_printer")
        gbe_add_test_run(test_crash_printer_sa_handler
            "${GBE_OUTPUT_ROOT}/${GBE_CONFIG_DIR}/tests/crash_printer")

        add_executable(test_crash_printer_sa_sigaction
            "${CMAKE_SOURCE_DIR}/crash_printer/linux.cpp"
            ${GBE_HELPER_SOURCES}
            "${CMAKE_SOURCE_DIR}/crash_printer/tests/test_linux_sa_sigaction.cpp"
        )
        gbe_prepare_target(test_crash_printer_sa_sigaction WITH_CONTROLLER)
        gbe_set_target_name(test_crash_printer_sa_sigaction "${GBE_TEST_CRASH_SA_SIGACTION_NAME}")
        gbe_set_target_output(test_crash_printer_sa_sigaction "tests/crash_printer")
        gbe_add_test_run(test_crash_printer_sa_sigaction
            "${GBE_OUTPUT_ROOT}/${GBE_CONFIG_DIR}/tests/crash_printer")

        if(GBE_WITH_GAMEPAD)
            add_executable(test_gamepad_linux
                "${CMAKE_SOURCE_DIR}/libs/gamepad/gamepad.c"
                "${CMAKE_SOURCE_DIR}/tests/gamepad/test_gamepad_linux.cpp"
            )
            gbe_prepare_target(test_gamepad_linux WITH_CONTROLLER)
            target_compile_definitions(test_gamepad_linux PRIVATE "GAMEPAD_TESTING")
            gbe_set_target_name(test_gamepad_linux "${GBE_TEST_GAMEPAD_NAME}")
            gbe_set_target_output(test_gamepad_linux "tests/gamepad")
            target_link_libraries(test_gamepad_linux PRIVATE m)
            gbe_add_test_run(test_gamepad_linux
                "${GBE_OUTPUT_ROOT}/${GBE_CONFIG_DIR}/tests/gamepad")
        endif()
    endif()
endif()
