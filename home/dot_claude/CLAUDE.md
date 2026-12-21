# How I work, in every project

- **Tools**: they come from my dotfiles (chezmoi). Do not install any with brew, apt, pip or npm on your own. Suggest
  `/dotfiles-add NAME`, which adds it to all my machines.
- **Python**: uv for everything: `uv run`, `uv add`, `uv sync`, `uvx`. Never `pip install` outside a venv, and never
  change the system's python3, because ROS 2 and apt need it. A script declares its dependencies inline
  (`#!/usr/bin/env -S uv run --script`). ruff formats and lints, ty checks types.
- **C++**: `cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`, then `cmake --build build -j`. Format with the project's
  own `.clang-format`.
- **Portable**: what I use has to work on macOS (Apple silicon) and Ubuntu (x86 and arm64), with and without a screen.
  In shell scripts, remember that macOS has bash 3.2 and BSD tools.
- **Small**: the simplest thing that works. No code, options or comments that nobody asked for.
