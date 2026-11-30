cmake_minimum_required(VERSION 3.24)

project(gbe_fork LANGUAGES C CXX)

if(WIN32)
    enable_language(RC)
endif()

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

include(GBEPlatform)
include(GBEUtils)
include(GBEDependencies)
include(GBEProto)
include(GBETargets)

message(STATUS "gbe_fork")
message(STATUS "  platform:       ${GBE_OS} (${GBE_ARCH})")
message(STATUS "  output root:    ${GBE_OUTPUT_ROOT}")
message(STATUS "  dependency root: ${GBE_DEPS_ROOT}")
message(STATUS "  build deps:     ${GBE_BUILD_DEPS}")
message(STATUS "  experimental:   ${GBE_BUILD_EXPERIMENTAL}")
