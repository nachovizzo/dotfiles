#!/bin/sh
cmake -B build >/dev/null && cmake --build build -j >/dev/null && ./build/main
