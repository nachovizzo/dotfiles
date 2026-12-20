cmake_minimum_required(VERSION 3.12)
project(test_project)

# Set build type
set(CMAKE_BUILD_TYPE Release)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

file(GLOB SOURCES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/*.cpp)
add_executable(main ${SOURCES})
# target_compile_options(main PRIVATE -Wall -Werror)
target_compile_features(main PRIVATE cxx_std_20)

# Find and link external libraries based on the #include lines in the sources
include(cmake/AutoDeps.cmake)
auto_link_dependencies(main)
