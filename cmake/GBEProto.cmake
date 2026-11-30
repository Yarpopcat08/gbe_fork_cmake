include_guard(GLOBAL)

# Generated protobuf code lives in the build tree, not in the source tree.
set(GBE_PROTO_GEN_DIR "${CMAKE_BINARY_DIR}/generated/proto/${GBE_OS_DIR}")
file(MAKE_DIRECTORY "${GBE_PROTO_GEN_DIR}" "${GBE_PROTO_GEN_DIR}/tf2")

if(GBE_BUILD_DEPS)
    # protoc is built by the dependency super-build.
elseif(NOT GBE_PROTOC_EXECUTABLE)
    message(FATAL_ERROR
        "No protoc executable was found. Build the dependencies with "
        "-DGBE_BUILD_DEPS=ON, or set -DGBE_PROTOC_EXECUTABLE=/path/to/protoc.")
elseif(NOT EXISTS "${GBE_PROTOC_EXECUTABLE}")
    message(FATAL_ERROR
        "protoc was not found at '${GBE_PROTOC_EXECUTABLE}'. "
        "Build the dependencies or set -DGBE_PROTOC_EXECUTABLE=/path/to/protoc.")
endif()

set(_gbe_steam_proto "${CMAKE_SOURCE_DIR}/dll/gc_steam/steammessages.proto")
set(_gbe_net_proto "${CMAKE_SOURCE_DIR}/dll/net.proto")
file(GLOB _gbe_tf2_protos CONFIGURE_DEPENDS
    "${CMAKE_SOURCE_DIR}/dll/gc_tf2/*.proto")

set(_gbe_proto_headers
    "${GBE_PROTO_GEN_DIR}/steammessages.pb.h"
    "${GBE_PROTO_GEN_DIR}/net.pb.h"
)
set(_gbe_proto_sources
    "${GBE_PROTO_GEN_DIR}/steammessages.pb.cc"
    "${GBE_PROTO_GEN_DIR}/net.pb.cc"
)

set(_gbe_tf2_headers)
set(_gbe_tf2_sources)
foreach(_proto IN LISTS _gbe_tf2_protos)
    get_filename_component(_proto_name "${_proto}" NAME_WE)
    list(APPEND _gbe_tf2_headers "${GBE_PROTO_GEN_DIR}/tf2/${_proto_name}.pb.h")
    list(APPEND _gbe_tf2_sources "${GBE_PROTO_GEN_DIR}/tf2/${_proto_name}.pb.cc")
endforeach()

list(APPEND _gbe_proto_headers ${_gbe_tf2_headers})
list(APPEND _gbe_proto_sources ${_gbe_tf2_sources})

set(_gbe_protoc_depends
    "${_gbe_steam_proto}"
    "${_gbe_net_proto}"
    ${_gbe_tf2_protos}
)
if(EXISTS "${GBE_PROTOC_EXECUTABLE}")
    list(APPEND _gbe_protoc_depends "${GBE_PROTOC_EXECUTABLE}")
endif()

add_custom_command(
    OUTPUT ${_gbe_proto_headers} ${_gbe_proto_sources}
    COMMAND "${CMAKE_COMMAND}" -E make_directory
        "${GBE_PROTO_GEN_DIR}" "${GBE_PROTO_GEN_DIR}/tf2"
    COMMAND "${GBE_PROTOC_EXECUTABLE}"
        "${_gbe_steam_proto}"
        "-I${CMAKE_SOURCE_DIR}/dll/gc_steam"
        "--cpp_out=${GBE_PROTO_GEN_DIR}"
    COMMAND "${GBE_PROTOC_EXECUTABLE}"
        ${_gbe_tf2_protos}
        "-I${CMAKE_SOURCE_DIR}/dll/gc_steam"
        "-I${CMAKE_SOURCE_DIR}/dll/gc_tf2"
        "--cpp_out=${GBE_PROTO_GEN_DIR}/tf2"
    COMMAND "${GBE_PROTOC_EXECUTABLE}"
        "${_gbe_net_proto}"
        "-I${CMAKE_SOURCE_DIR}/dll"
        "--cpp_out=${GBE_PROTO_GEN_DIR}"
    DEPENDS ${_gbe_protoc_depends}
    COMMENT "Generating protobuf C++ sources"
    VERBATIM
)

add_custom_target(gbe_proto_gen DEPENDS ${_gbe_proto_sources} ${_gbe_proto_headers})
if(GBE_BUILD_DEPS AND TARGET gbe_deps)
    add_dependencies(gbe_proto_gen gbe_deps)
endif()

set(GBE_PROTO_GENERATED_SOURCES "${_gbe_proto_sources}")
set(GBE_PROTO_GENERATED_HEADERS "${_gbe_proto_headers}")
