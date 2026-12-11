# The C samples: one program per sample, named <area>_<sample>, built into
# the build folder next to a copy of the BioLang library.
#
#   cmake -S c -B c/build -DBIOLANG_C_DIR=<unpacked biolang-c-<platform>>
#   cmake --build c/build
#
# BIOLANG_C_DIR holds include/biolang.h and lib/ with biolang.dll and
# biolang.lib (Windows), libbiolang.so (Linux) or libbiolang.dylib (macOS).
cmake_minimum_required(VERSION 3.16)
project(biolang_samples C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(BIOLANG_C_DIR "$ENV{BIOLANG_C_DIR}" CACHE PATH "the unpacked biolang-c-<platform> folder")
if(NOT EXISTS "${BIOLANG_C_DIR}/include/biolang.h")
  message(FATAL_ERROR "set BIOLANG_C_DIR to the unpacked biolang-c-<platform> folder (with include/biolang.h)")
endif()

# The library, as an imported target.
add_library(biolang SHARED IMPORTED)
set_target_properties(biolang PROPERTIES INTERFACE_INCLUDE_DIRECTORIES "${BIOLANG_C_DIR}/include")
if(WIN32)
  set(BIOLANG_RUNTIME "${BIOLANG_C_DIR}/lib/biolang.dll")
  if(MSVC)
    set(BIOLANG_IMPLIB "${BIOLANG_C_DIR}/lib/biolang.lib")
  else()
    # MinGW's linker links against the DLL itself.
    set(BIOLANG_IMPLIB "${BIOLANG_RUNTIME}")
  endif()
  set_target_properties(biolang PROPERTIES IMPORTED_LOCATION "${BIOLANG_RUNTIME}"
                                           IMPORTED_IMPLIB "${BIOLANG_IMPLIB}")
elseif(APPLE)
  set(BIOLANG_RUNTIME "${BIOLANG_C_DIR}/lib/libbiolang.dylib")
  set_target_properties(biolang PROPERTIES IMPORTED_LOCATION "${BIOLANG_RUNTIME}"
                                           IMPORTED_NO_SONAME TRUE)
else()
  set(BIOLANG_RUNTIME "${BIOLANG_C_DIR}/lib/libbiolang.so")
  set_target_properties(biolang PROPERTIES IMPORTED_LOCATION "${BIOLANG_RUNTIME}"
                                           IMPORTED_NO_SONAME TRUE)
endif()

# Programs land in the build folder itself, for every configuration, and
# find the library copied next to them.
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}")
foreach(config ${CMAKE_CONFIGURATION_TYPES} Debug Release RelWithDebInfo MinSizeRel)
  string(TOUPPER "${config}" config)
  set(CMAKE_RUNTIME_OUTPUT_DIRECTORY_${config} "${CMAKE_BINARY_DIR}")
endforeach()
if(APPLE)
  set(CMAKE_BUILD_RPATH "@loader_path")
else()
  set(CMAKE_BUILD_RPATH "$ORIGIN")
endif()

add_library(sample_common STATIC common/json.c common/sample.c)
target_include_directories(sample_common PUBLIC common)
target_link_libraries(sample_common PUBLIC biolang)
if(MSVC)
  target_compile_definitions(sample_common PUBLIC _CRT_SECURE_NO_WARNINGS)
elseif(MINGW)
  # C99 printf (%zu, %lld, two-digit exponents) on every Windows C runtime.
  target_compile_definitions(sample_common PUBLIC __USE_MINGW_ANSI_STDIO=1)
endif()
if(UNIX)
  target_link_libraries(sample_common PUBLIC m)
endif()

add_custom_target(copy_biolang ALL
  COMMAND ${CMAKE_COMMAND} -E copy_if_different "${BIOLANG_RUNTIME}" "${CMAKE_BINARY_DIR}"
  COMMENT "Copying the BioLang library next to the programs")

file(GLOB SAMPLE_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/*/*.c")
foreach(source ${SAMPLE_SOURCES})
  get_filename_component(sample "${source}" NAME_WE)
  get_filename_component(folder "${source}" DIRECTORY)
  get_filename_component(area "${folder}" NAME)
  if(area STREQUAL "common")
    continue()
  endif()
  add_executable(${area}_${sample} "${source}")
  target_link_libraries(${area}_${sample} PRIVATE sample_common)
  add_dependencies(${area}_${sample} copy_biolang)
endforeach()
