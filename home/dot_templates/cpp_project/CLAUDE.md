# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

C++20 scratch project for quick experiments, created from `~/.templates/cpp_project` by `create_cpp_project`. All top-level `*.cpp` files build into one executable, `main`, so only one of them can define `main()`. There are no tests and no linter configured.

## Commands

```sh
./build_and_run.sh           # configure, build, and run ./build/main
cmake -S . -B build          # configure only; prints "Auto-linked: <package>" for each library
clang-format -i main.cpp     # format (Google-based style, 4-space indent, 100 columns)
```

`tmuxinator` (via `.tmuxinator.yml`) opens vim next to an `entr` watcher that reruns `build_and_run.sh` when a file changes. Restart the watcher after adding a new file.

## External libraries

`cmake/AutoDeps.cmake` scans the `#include` lines of the top-level `*.cpp`, `*.h` and `*.hpp` files, then finds and links the matching libraries. Including a library from its table needs no CMake changes.

When you include a library that is not in the table:

1. Add one `_auto_dep(...)` line to the table in `cmake/AutoDeps.cmake`.
2. Run `./build_and_run.sh` to check that it links.

If a library is not installed, configuring stops with an install command. Give that command to the user instead of installing it yourself.

Limits: includes inside `/* */` or an inactive `#if` still count. Boost is linked headers-only, so compiled components (such as `program_options`) need their own `find_package` and link lines in `CMakeLists.txt`.

## Build notes

- `CMakeLists.txt` hardcodes `CMAKE_BUILD_TYPE` to `Release`, so passing `-DCMAKE_BUILD_TYPE=Debug` has no effect; edit the file to get a debug build.
- Compiler warnings are off: the `-Wall -Werror` line is commented out.
