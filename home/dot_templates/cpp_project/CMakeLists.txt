cmake_minimum_required(VERSION 3.16)

# Optimized, with what gdb needs. For another one: cmake -B build -DCMAKE_BUILD_TYPE=Debug
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type")
endif()
project(test_project CXX)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

file(GLOB SOURCES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/*.cpp)
add_executable(main ${SOURCES})
target_compile_features(main PRIVATE cxx_std_20)
target_compile_options(main PRIVATE -Wall -Wextra)

# Finds and links libraries from the #include lines in the sources
include(cmake/AutoDeps.cmake)
auto_link_dependencies(main)
