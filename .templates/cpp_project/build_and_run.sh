#!/bin/sh
cmake -Wno-dev -S . -B build 1>/dev/null && cmake --build build 1>/dev/null && ./build/main
