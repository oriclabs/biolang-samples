# The stress harness's C driver; stress/run_stress.py builds it:
#   cmake -S stress/c -B <build> -DBIOLANG_C_DIR=<biolang-c-<platform> folder> [-G "MinGW Makefiles"]
#   cmake --build <build>
# BIOLANG_C_DIR holds include/biolang.h and lib/ from a release's biolang-c archive.
cmake_minimum_required(VERSION 3.16)
project(biolang_stress C)

if(NOT BIOLANG_C_DIR)
  message(FATAL_ERROR "set -DBIOLANG_C_DIR to the folder with include/biolang.h and lib/")
endif()
file(TO_CMAKE_PATH "${BIOLANG_C_DIR}" BIOLANG_C_DIR)

add_executable(stress stress.c)
set_property(TARGET stress PROPERTY C_STANDARD 11)
target_include_directories(stress PRIVATE "${BIOLANG_C_DIR}/include")

if(WIN32)
  set(BIOLANG_DLL "${BIOLANG_C_DIR}/lib/biolang.dll")
  if(MSVC)
    # The import library; the source holds UTF-8 test strings.
    target_link_libraries(stress PRIVATE "${BIOLANG_C_DIR}/lib/biolang.lib" psapi)
    target_compile_options(stress PRIVATE /utf-8)
  else()
    # MinGW's linker takes the DLL itself.
    target_link_libraries(stress PRIVATE "${BIOLANG_DLL}" psapi)
    target_link_options(stress PRIVATE -static-libgcc)
  endif()
  add_custom_command(TARGET stress POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different "${BIOLANG_DLL}" "$<TARGET_FILE_DIR:stress>")
else()
  find_package(Threads REQUIRED)
  if(APPLE)
    set(BIOLANG_LIB "${BIOLANG_C_DIR}/lib/libbiolang.dylib")
  else()
    set(BIOLANG_LIB "${BIOLANG_C_DIR}/lib/libbiolang.so")
  endif()
  target_link_libraries(stress PRIVATE "${BIOLANG_LIB}" Threads::Threads)
  set_target_properties(stress PROPERTIES BUILD_RPATH "${BIOLANG_C_DIR}/lib")
endif()
