# The benchmark in C, with the JSON reader and the helpers of the C samples.
#   cmake -S benchmark/c -B benchmark/c/build -DCMAKE_BUILD_TYPE=Release -DBIOLANG_C_DIR=<unpacked biolang-c-<platform>>
#   cmake --build benchmark/c/build --config Release
cmake_minimum_required(VERSION 3.16)
project(biolang_benchmark C)
set(CMAKE_C_STANDARD 99)
set(BIOLANG_C_DIR "$ENV{BIOLANG_C_DIR}" CACHE PATH "the unpacked biolang-c-<platform> folder")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_BINARY_DIR}")

set(common "${CMAKE_SOURCE_DIR}/../../c/common")
add_executable(bench bench.c "${common}/json.c" "${common}/sample.c")
target_include_directories(bench PRIVATE "${common}" "${BIOLANG_C_DIR}/include")
if(WIN32 AND MSVC)
  target_compile_definitions(bench PRIVATE _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(bench PRIVATE "${BIOLANG_C_DIR}/lib/biolang.lib")
elseif(WIN32)
  target_link_libraries(bench PRIVATE "${BIOLANG_C_DIR}/lib/biolang.dll")
elseif(APPLE)
  target_link_libraries(bench PRIVATE "${BIOLANG_C_DIR}/lib/libbiolang.dylib")
else()
  target_link_libraries(bench PRIVATE "${BIOLANG_C_DIR}/lib/libbiolang.so" m)
endif()
