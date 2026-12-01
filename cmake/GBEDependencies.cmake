include_guard(GLOBAL)

# Building the bundled dependencies is optional. When enabled, a separate
# ExternalProject-based sub-build is created and every target that consumes a
# dependency depends on the aggregate "gbe_deps" target.
if(GBE_BUILD_DEPS)
    add_subdirectory("${CMAKE_CURRENT_LIST_DIR}/deps" "${CMAKE_BINARY_DIR}/gbe-deps")
endif()

set(_gbe_install_suffix "${GBE_DEPS_INSTALL_SUFFIX}")

# ---------------------------------------------------------------------------
# Include directories
# ---------------------------------------------------------------------------
set(GBE_DEP_INCLUDE_DIRS
    "${GBE_DEPS_ROOT}/libssq/include"
    "${GBE_DEPS_ROOT}/curl/${_gbe_install_suffix}/include"
    "${GBE_DEPS_ROOT}/protobuf/${_gbe_install_suffix}/include"
    "${GBE_DEPS_ROOT}/zlib/${_gbe_install_suffix}/include"
    "${GBE_DEPS_ROOT}/mbedtls/${_gbe_install_suffix}/include"
)

if(GBE_WITH_VOICE)
    list(APPEND GBE_DEP_INCLUDE_DIRS
        "${GBE_DEPS_ROOT}/opus/${_gbe_install_suffix}/include"
        "${GBE_DEPS_ROOT}/portaudio/${_gbe_install_suffix}/include")
endif()

if(GBE_WITH_SDL)
    list(APPEND GBE_DEP_INCLUDE_DIRS
        "${GBE_DEPS_ROOT}/sdl/${_gbe_install_suffix}/include")
endif()

if(GBE_LIBUNWIND)
    list(APPEND GBE_DEP_INCLUDE_DIRS
        "${GBE_DEPS_ROOT}/libunwind/${_gbe_install_suffix}/include")
endif()

if(GBE_WITH_OVERLAY AND GBE_BUILD_EXPERIMENTAL)
    list(APPEND GBE_DEP_INCLUDE_DIRS
        "${GBE_DEPS_ROOT}/ingame_overlay/${_gbe_install_suffix}/include"
        "${GBE_DEPS_ROOT}/ingame_overlay/deps/System/${_gbe_install_suffix}/include"
        "${GBE_DEPS_ROOT}/ingame_overlay/deps/mini_detour/${_gbe_install_suffix}/include")
endif()

# ---------------------------------------------------------------------------
# Imported static libraries
# ---------------------------------------------------------------------------
function(gbe_import_static_library target_name)
    cmake_parse_arguments(ARG "" "" "SEARCH_DIRS;NAMES" ${ARGN})

    if(NOT ARG_SEARCH_DIRS OR NOT ARG_NAMES)
        message(FATAL_ERROR "gbe_import_static_library(${target_name}): missing SEARCH_DIRS or NAMES")
    endif()

    set(_found "")
    foreach(_dir IN LISTS ARG_SEARCH_DIRS)
        foreach(_name IN LISTS ARG_NAMES)
            if(EXISTS "${_dir}/${_name}")
                set(_found "${_dir}/${_name}")
                break()
            endif()
        endforeach()
        if(_found)
            break()
        endif()
    endforeach()

    if(NOT _found AND GBE_BUILD_DEPS)
        # The dependency will be produced during the build. Pick the first
        # candidate; the lists below are ordered for the current platform.
        list(GET ARG_SEARCH_DIRS 0 _dir)
        list(GET ARG_NAMES 0 _name)
        set(_found "${_dir}/${_name}")
    endif()

    if(NOT _found)
        list(GET ARG_SEARCH_DIRS 0 _dir)
        message(FATAL_ERROR
            "Could not find dependency library '${target_name}' in '${_dir}'. "
            "Build the dependencies first (configure with -DGBE_BUILD_DEPS=ON) "
            "or point GBE_DEPS_ROOT at an existing dependency tree.")
    endif()

    if(NOT TARGET ${target_name})
        add_library(${target_name} STATIC IMPORTED GLOBAL)
    endif()
    set_target_properties(${target_name} PROPERTIES
        IMPORTED_LOCATION "${_found}")
endfunction()

function(gbe_dep_search_dirs out_var dep_rel)
    set(_dirs
        "${GBE_DEPS_ROOT}/${dep_rel}/${_gbe_install_suffix}/lib"
        "${GBE_DEPS_ROOT}/${dep_rel}/${_gbe_install_suffix}/lib64"
    )
    set(${out_var} "${_dirs}" PARENT_SCOPE)
endfunction()

# Names are ordered for the active toolchain. The build-deps path uses the
# first entry when the archive has not been produced yet.
if(WIN32 AND MSVC)
    set(_gbe_zlib_names      "zs.lib" "libzs.lib" "libz.a" "libzs.a")
    set(_gbe_curl_names      "libcurl.lib" "curl.lib" "libcurl.a")
    set(_gbe_protobuf_names  "libprotobuf.lib" "protobuf.lib" "libprotobuf.a")
    set(_gbe_absl_prefix     "")
    set(_gbe_absl_suffix     ".lib")
    set(_gbe_utf8_range_names "libutf8_range.lib" "utf8_range.lib" "libutf8_range.a")
    set(_gbe_utf8_validity_names "libutf8_validity.lib" "utf8_validity.lib" "libutf8_validity.a")
    set(_gbe_mbedcrypto_names "mbedcrypto.lib" "libmbedcrypto.a")
    set(_gbe_mbedtls_names    "mbedtls.lib" "libmbedtls.a")
    set(_gbe_mbedx509_names   "mbedx509.lib" "libmbedx509.a")
    set(_gbe_opus_names       "opus.lib" "libopus.a")
    set(_gbe_portaudio_names  "portaudio.lib" "libportaudio.a")
    set(_gbe_sdl_names        "SDL3-static.lib" "SDL3.lib" "libSDL3-static.a" "libSDL3.a")
    set(_gbe_unwind_names     "unwind.lib" "libunwind.lib" "libunwind.a")
    set(_gbe_ssq_names        "ssq.lib" "libssq.a")
    set(_gbe_overlay_names    "ingame_overlay.lib" "libingame_overlay.a")
    set(_gbe_system_names     "system.lib" "libsystem.a")
    set(_gbe_mini_detour_names "mini_detour.lib" "libmini_detour.a")
elseif(WIN32)
    set(_gbe_zlib_names      "libzs.a" "libz.a")
    set(_gbe_curl_names      "libcurl.a")
    set(_gbe_protobuf_names  "libprotobuf.a")
    set(_gbe_absl_prefix     "lib")
    set(_gbe_absl_suffix     ".a")
    set(_gbe_utf8_range_names "libutf8_range.a")
    set(_gbe_utf8_validity_names "libutf8_validity.a")
    set(_gbe_mbedcrypto_names "libmbedcrypto.a")
    set(_gbe_mbedtls_names    "libmbedtls.a")
    set(_gbe_mbedx509_names   "libmbedx509.a")
    set(_gbe_opus_names       "libopus.a")
    set(_gbe_portaudio_names  "libportaudio.a")
    set(_gbe_sdl_names        "libSDL3.a" "libSDL3-static.a")
    set(_gbe_unwind_names     "libunwind.a")
    set(_gbe_ssq_names        "libssq.a")
    set(_gbe_overlay_names    "libingame_overlay.a")
    set(_gbe_system_names     "libsystem.a")
    set(_gbe_mini_detour_names "libmini_detour.a")
else()
    set(_gbe_zlib_names      "libz.a")
    set(_gbe_curl_names      "libcurl.a")
    set(_gbe_protobuf_names  "libprotobuf.a")
    set(_gbe_absl_prefix     "lib")
    set(_gbe_absl_suffix     ".a")
    set(_gbe_utf8_range_names "libutf8_range.a")
    set(_gbe_utf8_validity_names "libutf8_validity.a")
    set(_gbe_mbedcrypto_names "libmbedcrypto.a")
    set(_gbe_mbedtls_names    "libmbedtls.a")
    set(_gbe_mbedx509_names   "libmbedx509.a")
    set(_gbe_opus_names       "libopus.a")
    set(_gbe_portaudio_names  "libportaudio.a")
    set(_gbe_sdl_names        "libSDL3.a")
    set(_gbe_unwind_names     "libunwind.a")
    set(_gbe_ssq_names        "libssq.a")
    set(_gbe_overlay_names    "libingame_overlay.a")
    set(_gbe_system_names     "libsystem.a")
    set(_gbe_mini_detour_names "libmini_detour.a")
endif()

# libssq does not install its static archive, so use its build directory.
if(GBE_DEPS_MULTI_CONFIG)
    set(_gbe_ssq_search_dirs
        "${GBE_DEPS_ROOT}/libssq/build${GBE_DEP_SUFFIX}/Release"
        "${GBE_DEPS_ROOT}/libssq/build${GBE_DEP_SUFFIX}"
        "${GBE_DEPS_ROOT}/libssq/${_gbe_install_suffix}/lib"
    )
else()
    set(_gbe_ssq_search_dirs
        "${GBE_DEPS_ROOT}/libssq/build${GBE_DEP_SUFFIX}"
        "${GBE_DEPS_ROOT}/libssq/build${GBE_DEP_SUFFIX}/Release"
        "${GBE_DEPS_ROOT}/libssq/${_gbe_install_suffix}/lib"
    )
endif()
gbe_import_static_library(gbe_dep_ssq
    SEARCH_DIRS ${_gbe_ssq_search_dirs}
    NAMES ${_gbe_ssq_names})

gbe_dep_search_dirs(_gbe_zlib_dirs zlib)
gbe_import_static_library(gbe_dep_zlib
    SEARCH_DIRS ${_gbe_zlib_dirs}
    NAMES ${_gbe_zlib_names})

gbe_dep_search_dirs(_gbe_curl_dirs curl)
gbe_import_static_library(gbe_dep_curl
    SEARCH_DIRS ${_gbe_curl_dirs}
    NAMES ${_gbe_curl_names})

gbe_dep_search_dirs(_gbe_mbedtls_dirs mbedtls)
gbe_import_static_library(gbe_dep_mbedcrypto
    SEARCH_DIRS ${_gbe_mbedtls_dirs}
    NAMES ${_gbe_mbedcrypto_names})
gbe_import_static_library(gbe_dep_mbedtls
    SEARCH_DIRS ${_gbe_mbedtls_dirs}
    NAMES ${_gbe_mbedtls_names})
gbe_import_static_library(gbe_dep_mbedx509
    SEARCH_DIRS ${_gbe_mbedtls_dirs}
    NAMES ${_gbe_mbedx509_names})

if(GBE_WITH_VOICE)
    gbe_dep_search_dirs(_gbe_opus_dirs opus)
    gbe_import_static_library(gbe_dep_opus
        SEARCH_DIRS ${_gbe_opus_dirs}
        NAMES ${_gbe_opus_names})

    gbe_dep_search_dirs(_gbe_portaudio_dirs portaudio)
    gbe_import_static_library(gbe_dep_portaudio
        SEARCH_DIRS ${_gbe_portaudio_dirs}
        NAMES ${_gbe_portaudio_names})
endif()

if(GBE_WITH_SDL)
    gbe_dep_search_dirs(_gbe_sdl_dirs sdl)
    gbe_import_static_library(gbe_dep_sdl
        SEARCH_DIRS ${_gbe_sdl_dirs}
        NAMES ${_gbe_sdl_names})
endif()

if(GBE_LIBUNWIND)
    gbe_dep_search_dirs(_gbe_libunwind_dirs libunwind)
    gbe_import_static_library(gbe_dep_unwind
        SEARCH_DIRS ${_gbe_libunwind_dirs}
        NAMES ${_gbe_unwind_names})
endif()

gbe_dep_search_dirs(_gbe_protobuf_dirs protobuf)
gbe_import_static_library(gbe_dep_protobuf
    SEARCH_DIRS ${_gbe_protobuf_dirs}
    NAMES ${_gbe_protobuf_names})

set(_gbe_absl_names
    absl_base
    absl_city
    absl_civil_time
    absl_cord
    absl_cordz_functions
    absl_cordz_handle
    absl_cordz_info
    absl_cordz_sample_token
    absl_cord_internal
    absl_crc32c
    absl_crc_cord_state
    absl_crc_cpu_detect
    absl_crc_internal
    absl_debugging_internal
    absl_decode_rust_punycode
    absl_demangle_internal
    absl_demangle_rust
    absl_die_if_null
    absl_examine_stack
    absl_exponential_biased
    absl_failure_signal_handler
    absl_flags_commandlineflag
    absl_flags_commandlineflag_internal
    absl_flags_config
    absl_flags_internal
    absl_flags_marshalling
    absl_flags_parse
    absl_flags_private_handle_accessor
    absl_flags_program_name
    absl_flags_reflection
    absl_flags_usage
    absl_flags_usage_internal
    absl_graphcycles_internal
    absl_hash
    absl_hashtablez_sampler
    absl_int128
    absl_kernel_timeout_internal
    absl_leak_check
    absl_log_flags
    absl_log_globals
    absl_log_initialize
    absl_log_internal_check_op
    absl_log_internal_conditions
    absl_log_internal_fnmatch
    absl_log_internal_format
    absl_log_internal_globals
    absl_log_internal_log_sink_set
    absl_log_internal_message
    absl_log_internal_nullguard
    absl_log_internal_proto
    absl_log_internal_structured_proto
    absl_log_severity
    absl_log_sink
    absl_low_level_hash
    absl_malloc_internal
    absl_periodic_sampler
    absl_poison
    absl_random_distributions
    absl_random_internal_distribution_test_util
    absl_random_internal_platform
    absl_random_internal_entropy_pool
    absl_random_internal_randen
    absl_random_internal_randen_hwaes
    absl_random_internal_randen_hwaes_impl
    absl_random_internal_randen_slow
    absl_random_internal_seed_material
    absl_random_seed_gen_exception
    absl_random_seed_sequences
    absl_raw_hash_set
    absl_raw_logging_internal
    absl_scoped_set_env
    absl_spinlock_wait
    absl_stacktrace
    absl_status
    absl_statusor
    absl_strerror
    absl_strings
    absl_strings_internal
    absl_string_view
    absl_str_format_internal
    absl_symbolize
    absl_synchronization
    absl_throw_delegate
    absl_time
    absl_time_zone
    absl_tracing_internal
    absl_utf8_for_code_point
    absl_vlog_config_internal
)

set(GBE_DEP_LIBS
    gbe_dep_ssq
    gbe_dep_zlib
    gbe_dep_curl
    gbe_dep_mbedcrypto
    gbe_dep_mbedtls
    gbe_dep_mbedx509
)
if(GBE_LIBUNWIND)
    list(APPEND GBE_DEP_LIBS gbe_dep_unwind)
endif()
if(GBE_WITH_VOICE)
    list(APPEND GBE_DEP_LIBS gbe_dep_opus gbe_dep_portaudio)
endif()
if(GBE_WITH_SDL)
    list(APPEND GBE_DEP_LIBS gbe_dep_sdl)
endif()
list(APPEND GBE_DEP_LIBS gbe_dep_protobuf)

foreach(_absl IN LISTS _gbe_absl_names)
    set(_target "gbe_dep_${_absl}")
    gbe_import_static_library(${_target}
        SEARCH_DIRS ${_gbe_protobuf_dirs}
        NAMES "${_gbe_absl_prefix}${_absl}${_gbe_absl_suffix}" "${_absl}.lib" "lib${_absl}.a")
    list(APPEND GBE_DEP_LIBS ${_target})
endforeach()

gbe_import_static_library(gbe_dep_utf8_range
    SEARCH_DIRS ${_gbe_protobuf_dirs}
    NAMES ${_gbe_utf8_range_names})
gbe_import_static_library(gbe_dep_utf8_validity
    SEARCH_DIRS ${_gbe_protobuf_dirs}
    NAMES ${_gbe_utf8_validity_names})
list(APPEND GBE_DEP_LIBS gbe_dep_utf8_range gbe_dep_utf8_validity)

# ---------------------------------------------------------------------------
# Overlay dependencies
# ---------------------------------------------------------------------------
set(GBE_OVERLAY_LIBS "")
if(GBE_WITH_OVERLAY AND GBE_BUILD_EXPERIMENTAL)
    set(_gbe_overlay_search
        "${GBE_DEPS_ROOT}/ingame_overlay/${_gbe_install_suffix}/lib")
    set(_gbe_system_search
        "${GBE_DEPS_ROOT}/ingame_overlay/deps/System/${_gbe_install_suffix}/lib")
    set(_gbe_mini_detour_search
        "${GBE_DEPS_ROOT}/ingame_overlay/deps/mini_detour/${_gbe_install_suffix}/lib")

    gbe_import_static_library(gbe_dep_ingame_overlay
        SEARCH_DIRS ${_gbe_overlay_search}
        NAMES ${_gbe_overlay_names})
    gbe_import_static_library(gbe_dep_overlay_system
        SEARCH_DIRS ${_gbe_system_search}
        NAMES ${_gbe_system_names})
    gbe_import_static_library(gbe_dep_overlay_mini_detour
        SEARCH_DIRS ${_gbe_mini_detour_search}
        NAMES ${_gbe_mini_detour_names})

    set(GBE_OVERLAY_LIBS
        gbe_dep_ingame_overlay
        gbe_dep_overlay_system
        gbe_dep_overlay_mini_detour)
endif()

# ---------------------------------------------------------------------------
# Validate pre-built dependency directories
# ---------------------------------------------------------------------------
if(NOT GBE_BUILD_DEPS)
    foreach(_inc IN LISTS GBE_DEP_INCLUDE_DIRS)
        if(NOT EXISTS "${_inc}")
            message(FATAL_ERROR
                "Missing dependency include directory: ${_inc}\n"
                "Build the dependencies with -DGBE_BUILD_DEPS=ON, or set "
                "GBE_DEPS_ROOT to an existing dependency tree.")
        endif()
    endforeach()
endif()
