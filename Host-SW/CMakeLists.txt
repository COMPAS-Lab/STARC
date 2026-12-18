cmake_minimum_required(VERSION 3.5)
project(riscv_npu_app)

include_directories(include)

file(GLOB SOURCES "src/*.cc")

set(GCC_COVERAGE_FLAGS "-std=c++0x -O2 -g3 -Wall")
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} ${GCC_COVERAGE_FLAGS}")

add_executable(riscv_npu_app ${SOURCES})

# Optional site-specific paths (see ../Dependencies.md)
set(READELF_PATH "" CACHE STRING "Path to riscv64-unknown-elf-readelf (default: found on PATH)")
set(STARC_WEIGHTS_DIR "" CACHE STRING "Directory holding compiled model weights")
if(READELF_PATH)
  target_compile_definitions(riscv_npu_app PRIVATE READELF_PATH="${READELF_PATH}")
endif()
if(STARC_WEIGHTS_DIR)
  target_compile_definitions(riscv_npu_app PRIVATE STARC_WEIGHTS_DIR="${STARC_WEIGHTS_DIR}")
endif()
