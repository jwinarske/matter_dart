# CMakeLists.txt — matter_dart C++ bridge
#
# Builds libmatter_bridge.so (Linux) / libmatter_bridge.dylib (macOS).
# The configuration mirrors hooks/build.dart exactly so that both the Dart
# build-hook and this CMake file produce an identical binary.
#
# ── Quick-start ───────────────────────────────────────────────────────────────
#
#   cmake -B build \
#         -DMATTER_SDK_PATH=~/.matter/connectedhomeip \
#         -DMATTER_BUILD_DIR=~/.matter/connectedhomeip/out/linux-x64 \
#         src/
#   cmake --build build
#
# Or, to let the CMake file also run gn + ninja for you, pass
# -DMATTER_SKIP_BUILD=OFF (the default) and only set MATTER_SDK_PATH.
#
# ── Environment variable overrides ────────────────────────────────────────────
#
#   MATTER_SDK_PATH   — path to a pre-cloned connectedhomeip repo
#   MATTER_BUILD_DIR  — path to a pre-built GN/Ninja output directory
#   MATTER_SKIP_BUILD — set to "1" to skip SDK build (same as hooks/build.dart)
#   DART_SDK_PATH     — Dart SDK root (contains include/dart_api_dl.c)
#   DART_API_DL_C     — explicit full path to dart_api_dl.c

cmake_minimum_required(VERSION 3.20)

project(matter_bridge
    VERSION     0.1.0
    DESCRIPTION "Matter smart-home bridge shared library for Dart FFI"
    LANGUAGES   CXX C
)

# ── Language standards ────────────────────────────────────────────────────────

set(CMAKE_CXX_STANDARD          17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD            11)
set(CMAKE_C_STANDARD_REQUIRED   ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# ── Platform / IDE guard ──────────────────────────────────────────────────────
# connectedhomeip only builds on Linux and macOS (it requires bash, gn, ninja,
# and POSIX platform layers that are absent on Windows).
#
# On Windows / MSVC we configure an IDE-only target so that CLion can parse all
# bridge source files for code completion and syntax highlighting without
# needing the actual SDK or any native libraries.  The shared library cannot be
# linked in this mode — set MATTER_IDE_ONLY=OFF explicitly to attempt a build.

if(WIN32 OR MSVC)
    set(_ide_only_default ON)
else()
    set(_ide_only_default OFF)
endif()

option(MATTER_IDE_ONLY
    "Configure an IDE-analysis-only target (no linking). Auto-ON on Windows."
    ${_ide_only_default})

if(MATTER_IDE_ONLY)
    message(STATUS "")
    message(STATUS "┌─────────────────────────────────────────────────────────┐")
    message(STATUS "│  matter_bridge — IDE-only mode                          │")
    message(STATUS "│                                                         │")
    message(STATUS "│  Windows / MSVC detected (or MATTER_IDE_ONLY=ON).       │")
    message(STATUS "│  The Matter SDK requires Linux or macOS; no linking     │")
    message(STATUS "│  will be attempted.  All source files are exposed for   │")
    message(STATUS "│  code completion and syntax analysis in your IDE.       │")
    message(STATUS "│                                                         │")
    message(STATUS "│  To build for real, target a Linux/macOS toolchain or  │")
    message(STATUS "│  use the Dart build hook (hooks/build.dart).            │")
    message(STATUS "└─────────────────────────────────────────────────────────┘")
    message(STATUS "")
endif()

# ── User-configurable cache variables ─────────────────────────────────────────
# These mirror the env vars consumed by hooks/build.dart.

set(MATTER_SDK_PATH  "" CACHE PATH
    "Path to the cloned connectedhomeip repository  [env: MATTER_SDK_PATH]")
set(MATTER_BUILD_DIR "" CACHE PATH
    "Path to the GN/Ninja build-output directory    [env: MATTER_BUILD_DIR]")
set(DART_SDK_PATH    "" CACHE PATH
    "Dart SDK root (contains include/dart_api_dl.c) [env: DART_SDK_PATH]")
set(MATTER_ARCH      "" CACHE STRING
    "Target CPU override for gn gen (e.g. arm64).   Leave empty to auto-detect.")

option(MATTER_SKIP_BUILD
    "Skip building the Matter SDK — assumes it is already built  [env: MATTER_SKIP_BUILD=1]"
    OFF)

# ── Honour environment variable overrides (same names as hooks/build.dart) ────

macro(_env_fallback VAR ENV_VAR)
    if(NOT ${VAR} AND DEFINED ENV{${ENV_VAR}})
        set(${VAR} "$ENV{${ENV_VAR}}")
    endif()
endmacro()

_env_fallback(MATTER_SDK_PATH   MATTER_SDK_PATH)
_env_fallback(MATTER_BUILD_DIR  MATTER_BUILD_DIR)
_env_fallback(DART_SDK_PATH     DART_SDK_PATH)

if(NOT MATTER_SKIP_BUILD AND DEFINED ENV{MATTER_SKIP_BUILD})
    if("$ENV{MATTER_SKIP_BUILD}" STREQUAL "1")
        set(MATTER_SKIP_BUILD ON)
    endif()
endif()

# ── Validate MATTER_SDK_PATH (skipped in IDE-only mode) ───────────────────────

if(NOT MATTER_IDE_ONLY)
    if(NOT MATTER_SDK_PATH OR NOT EXISTS "${MATTER_SDK_PATH}")
        message(FATAL_ERROR
            "MATTER_SDK_PATH is not set or does not exist.\n"
            "Pass it on the cmake command line:\n"
            "  cmake -DMATTER_SDK_PATH=/path/to/connectedhomeip ...")
    endif()
else()
    if(NOT MATTER_SDK_PATH)
        message(STATUS "MATTER_SDK_PATH not set — SDK headers unavailable in IDE")
    endif()
endif()

# ── Optional: build the Matter SDK via gn + ninja ─────────────────────────────
# Skipped entirely in IDE-only mode.

if(NOT MATTER_IDE_ONLY)
    if(NOT MATTER_BUILD_DIR)
        # Default output location (matches hooks/build.dart fallback)
        if(CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64|arm64")
            set(_arch_str "linux-arm64")
        else()
            set(_arch_str "linux-x64")
        endif()
        if(MATTER_ARCH)
            set(_arch_str "linux-${MATTER_ARCH}")
        endif()
        set(MATTER_BUILD_DIR
            "${CMAKE_BINARY_DIR}/matter_sdk_out/${_arch_str}")
    endif()

    set(_sdk_stamp "${CMAKE_BINARY_DIR}/.matter_sdk_built")

    if(NOT MATTER_SKIP_BUILD AND NOT EXISTS "${_sdk_stamp}")
        message(STATUS "")
        message(STATUS "──────────────────────────────────────────────────────────")
        message(STATUS " Building Matter SDK — this may take 15–45 minutes")
        message(STATUS "   SDK : ${MATTER_SDK_PATH}")
        message(STATUS "   Out : ${MATTER_BUILD_DIR}")
        message(STATUS "──────────────────────────────────────────────────────────")
        message(STATUS "")

        # GN args for a minimal controller-only build (mirrors hooks/build.dart)
        set(_gn_args
            "chip_build_controller=true"
            "is_debug=false"
            "chip_detail_logging=false"
            "chip_progress_logging=true"
            "enable_rtti=false"
            "chip_build_tests=false"
            "chip_build_tools=false"
        )
        if(MATTER_ARCH STREQUAL "arm64")
            list(APPEND _gn_args "target_cpu=\"arm64\"")
        endif()
        list(JOIN _gn_args " " _gn_args_str)

        # Custom target: matter_sdk_bootstrap (activate.sh)
        add_custom_target(matter_sdk_bootstrap
            COMMAND bash -c "source ${MATTER_SDK_PATH}/scripts/activate.sh"
            WORKING_DIRECTORY "${MATTER_SDK_PATH}"
            COMMENT "Bootstrapping Matter SDK environment (activate.sh)"
            VERBATIM
        )

        # Custom target: matter_sdk_gn
        add_custom_target(matter_sdk_gn
            COMMAND gn gen "${MATTER_BUILD_DIR}" "--args=${_gn_args_str}"
            WORKING_DIRECTORY "${MATTER_SDK_PATH}"
            COMMENT "Running gn gen for Matter SDK"
            DEPENDS matter_sdk_bootstrap
            VERBATIM
        )

        # Custom target: matter_sdk_ninja
        add_custom_target(matter_sdk_ninja
            COMMAND ninja -C "${MATTER_BUILD_DIR}" src/controller:controller
            WORKING_DIRECTORY "${MATTER_SDK_PATH}"
            COMMENT "Building Matter SDK controller target with ninja"
            DEPENDS matter_sdk_gn
            VERBATIM
        )

        # Write the stamp after a successful build
        add_custom_target(matter_sdk_stamp
            COMMAND ${CMAKE_COMMAND} -E touch "${_sdk_stamp}"
            DEPENDS matter_sdk_ninja
            VERBATIM
        )
    else()
        if(EXISTS "${_sdk_stamp}")
            message(STATUS "Matter SDK already built (stamp: ${_sdk_stamp})")
        else()
            message(STATUS "MATTER_SKIP_BUILD=ON — skipping SDK build")
        endif()
    endif()

    if(MATTER_SKIP_BUILD AND NOT EXISTS "${MATTER_BUILD_DIR}")
        message(FATAL_ERROR
            "MATTER_BUILD_DIR does not exist: ${MATTER_BUILD_DIR}\n"
            "Either build the SDK first or set MATTER_SKIP_BUILD=OFF.")
    endif()
endif() # NOT MATTER_IDE_ONLY

# ── Locate dart_api_dl.c + dart_api_dl.h ─────────────────────────────────────
# Mirrors _findDartApiDlC() in hooks/build.dart.
# Search order:
#   1. DART_API_DL_C env var  (explicit file override)
#   2. DART_SDK_PATH/include/ (explicit SDK root variable)
#   3. dart executable in PATH → derive SDK root
#   4. src/ directory          (manually copied fallback)
# In IDE-only mode a missing dart_api_dl.c only produces a WARNING.

set(DART_API_DL_C_FILE "" CACHE FILEPATH
    "Full path to dart_api_dl.c  [env: DART_API_DL_C]")

if(NOT DART_API_DL_C_FILE AND DEFINED ENV{DART_API_DL_C}
        AND EXISTS "$ENV{DART_API_DL_C}")
    set(DART_API_DL_C_FILE "$ENV{DART_API_DL_C}")
endif()

if(NOT DART_API_DL_C_FILE)
    if(DART_SDK_PATH AND EXISTS "${DART_SDK_PATH}/include/dart_api_dl.c")
        set(DART_API_DL_C_FILE "${DART_SDK_PATH}/include/dart_api_dl.c")
        set(_dart_include_dir  "${DART_SDK_PATH}/include")
    else()
        find_program(_dart_exe NAMES dart dart.bat)
        if(_dart_exe)
            get_filename_component(_dart_bin "${_dart_exe}" DIRECTORY)
            get_filename_component(_dart_sdk "${_dart_bin}" DIRECTORY)
            if(EXISTS "${_dart_sdk}/include/dart_api_dl.c")
                set(DART_API_DL_C_FILE "${_dart_sdk}/include/dart_api_dl.c")
                set(_dart_include_dir  "${_dart_sdk}/include")
            endif()
        endif()
    endif()
endif()

if(NOT DART_API_DL_C_FILE
        AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/dart_api_dl.c")
    set(DART_API_DL_C_FILE "${CMAKE_CURRENT_SOURCE_DIR}/dart_api_dl.c")
    set(_dart_include_dir  "${CMAKE_CURRENT_SOURCE_DIR}")
endif()

if(NOT DART_API_DL_C_FILE)
    if(MATTER_IDE_ONLY)
        message(WARNING
            "dart_api_dl.c not found — dart_api_dl.h will be missing from IDE "
            "include paths.  Set -DDART_SDK_PATH=<dart-sdk-root> to fix.")
        # Provide a stub path so the target still configures
        set(DART_API_DL_C_FILE "${CMAKE_CURRENT_SOURCE_DIR}/dart_api_dl.c")
        set(_dart_include_dir  "${CMAKE_CURRENT_SOURCE_DIR}")
    else()
        message(FATAL_ERROR
            "dart_api_dl.c not found.  Fix options:\n"
            "  1. Set -DDART_SDK_PATH=/path/to/dart-sdk\n"
            "  2. Copy <dart_sdk>/include/dart_api_dl.c to "
            "${CMAKE_CURRENT_SOURCE_DIR}/\n"
            "  3. Set the DART_API_DL_C environment variable to the full path\n"
            "  4. Ensure 'dart' is in your PATH")
    endif()
endif()

if(NOT _dart_include_dir)
    get_filename_component(_dart_include_dir "${DART_API_DL_C_FILE}" DIRECTORY)
endif()

message(STATUS "dart_api_dl.c    : ${DART_API_DL_C_FILE}")
message(STATUS "Dart include dir : ${_dart_include_dir}")

# ── Bridge source files ───────────────────────────────────────────────────────

set(MATTER_BRIDGE_SOURCES
    "${CMAKE_CURRENT_SOURCE_DIR}/matter_bridge.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/attribute_bridge.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/commissioning_bridge.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/group_bridge.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/tlv_decoder.cpp"
)

# dart_api_dl.c is only added when it actually exists (avoids configure error
# in IDE-only mode when the file is absent)
if(EXISTS "${DART_API_DL_C_FILE}")
    list(APPEND MATTER_BRIDGE_SOURCES "${DART_API_DL_C_FILE}")
endif()

# ── Shared library target ─────────────────────────────────────────────────────

add_library(matter_bridge SHARED ${MATTER_BRIDGE_SOURCES})

set_target_properties(matter_bridge PROPERTIES
    PREFIX      "lib"
    OUTPUT_NAME "matter_bridge"
)

# ── Compile definitions ───────────────────────────────────────────────────────

target_compile_definitions(matter_bridge PRIVATE
    CHIP_HAVE_CONFIG_H
    $<$<BOOL:${MATTER_IDE_ONLY}>:MATTER_IDE_ONLY>
)

# ── Compile options ───────────────────────────────────────────────────────────

if(NOT MSVC)
    target_compile_options(matter_bridge PRIVATE
        $<$<COMPILE_LANGUAGE:CXX>:-O2>
        $<$<COMPILE_LANGUAGE:C>:  -O2>
    )
endif()

# ── Include directories ───────────────────────────────────────────────────────

target_include_directories(matter_bridge PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "${_dart_include_dir}"
)

# Add Matter SDK headers when MATTER_SDK_PATH is set (even in IDE-only mode,
# this gives the IDE full type information from the SDK headers).
if(MATTER_SDK_PATH AND EXISTS "${MATTER_SDK_PATH}")
    target_include_directories(matter_bridge PRIVATE
        "${MATTER_SDK_PATH}/src"
        "${MATTER_SDK_PATH}/src/include"
        "${MATTER_SDK_PATH}/src/lib"
        "${MATTER_SDK_PATH}/src/app"
        "${MATTER_SDK_PATH}/src/controller"
        "${MATTER_SDK_PATH}/third_party/nlassert/repo/include"
        "${MATTER_SDK_PATH}/third_party/nlio/repo/include"
        "${MATTER_SDK_PATH}/zzz_generated/app-common"
    )
endif()

# ── Link libraries (real build only — skipped in IDE-only mode) ───────────────

if(NOT MATTER_IDE_ONLY)
    set(_sdk_obj "${MATTER_BUILD_DIR}/obj/src")

    if(APPLE)
        set(_platform_lib "${_sdk_obj}/platform/darwin/libDarwin.a")
    else()
        set(_platform_lib "${_sdk_obj}/platform/linux/libLinux.a")
    endif()

    set(_matter_static_libs
        "${_sdk_obj}/controller/libController.a"
        "${_sdk_obj}/app/libCHIPAppLayer.a"
        "${_sdk_obj}/messaging/libMessaging.a"
        "${_sdk_obj}/transport/libTransport.a"
        "${_sdk_obj}/crypto/libChipCrypto.a"
        "${_sdk_obj}/system/libSystemLayer.a"
        "${_platform_lib}"
        "${_sdk_obj}/inet/libInetLayer.a"
        "${_sdk_obj}/lib/support/libSupportLayer.a"
    )

    foreach(_lib IN LISTS _matter_static_libs)
        if(NOT EXISTS "${_lib}")
            message(STATUS
                "  (SDK not yet built — ${_lib} will be created by matter_sdk_ninja)")
        endif()
        target_link_libraries(matter_bridge PRIVATE "${_lib}")
    endforeach()

    find_package(Threads REQUIRED)
    target_link_libraries(matter_bridge PRIVATE
        Threads::Threads
        ${CMAKE_DL_LIBS}
    )

    if(APPLE)
        target_link_libraries(matter_bridge PRIVATE "-framework Foundation")
    elseif(UNIX)
        target_link_libraries(matter_bridge PRIVATE atomic)
    endif()

    if(TARGET matter_sdk_stamp)
        add_dependencies(matter_bridge matter_sdk_stamp)
    endif()
endif() # NOT MATTER_IDE_ONLY

# ── Install rules ─────────────────────────────────────────────────────────────

include(GNUInstallDirs)

install(TARGETS matter_bridge
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
)
install(FILES
    "${CMAKE_CURRENT_SOURCE_DIR}/matter_bridge.h"
    "${CMAKE_CURRENT_SOURCE_DIR}/matter_types.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/matter_dart"
)

# ── Configuration summary ─────────────────────────────────────────────────────

message(STATUS "")
message(STATUS "══════════════════════════════════════════════════════════")
message(STATUS " matter_bridge configuration summary")
message(STATUS "──────────────────────────────────────────────────────────")
message(STATUS "  Platform       : ${CMAKE_SYSTEM_NAME} ${CMAKE_SYSTEM_PROCESSOR}")
message(STATUS "  Compiler       : ${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION}")
message(STATUS "  IDE-only mode  : ${MATTER_IDE_ONLY}")
message(STATUS "  Matter SDK     : ${MATTER_SDK_PATH}")
message(STATUS "  SDK build dir  : ${MATTER_BUILD_DIR}")
message(STATUS "  Skip SDK build : ${MATTER_SKIP_BUILD}")
message(STATUS "  dart_api_dl.c  : ${DART_API_DL_C_FILE}")
if(NOT MATTER_IDE_ONLY)
    message(STATUS "  Output         : libmatter_bridge${CMAKE_SHARED_LIBRARY_SUFFIX}")
else()
    message(STATUS "  Output         : (not linked in IDE-only mode)")
endif()
message(STATUS "══════════════════════════════════════════════════════════")
message(STATUS "")

