---
name: dotfiles_add
description: Adds a command-line tool to my dotfiles, so that every machine gets it. Finds it for macOS and Linux, tests the install in a container, opens a pull request, waits for CI, merges it and installs the tool here.
argument-hint: <tool>
disable-model-invocation: true
allowed-tools: Read Edit Bash("${CLAUDE_SKILL_DIR}/tool.sh" *)
---

Add this tool to my dotfiles: $ARGUMENTS

Every tool has one line in `home/.chezmoidata/tools.toml`. The comment at the top of that file explains the format. NAME
below is the command I will type, such as `rg`.

1. Run `"${CLAUDE_SKILL_DIR}/tool.sh" where NAME` to see where it can come from.
   - Different programs share names: conda-forge's `fd` is not the file finder, which is `fd-find` there. Compare
     descriptions and homepages. Where a source shows nothing, look up the names it may have there (`ripgrep`, `git-delta`).
   - Prefer Homebrew and conda-forge. PyPI (`from = "uv"`) is for Python tools, and for programs that have wheels for
     every platform. apt is the last choice, because it needs root.
   - Stop here and tell me if it is in the list already, if a tool in the list does the same job (name it, and ask), or if
     it does not exist for one of macOS arm64, Linux x86_64 and Linux arm64.
2. Run `"${CLAUDE_SKILL_DIR}/tool.sh" start NAME`. It prints a folder. In the `tools.toml` of that folder, add one line in
   the right group, sorted by name, with only what differs from the defaults. A program with a window goes in `[desktop]`.
3. Run `"${CLAUDE_SKILL_DIR}/tool.sh" ship NAME` in the background, and tell me that I can keep working. It takes about 10
   minutes, or longer when GitHub has no free Macs.
   - If it fails because of the line you added, correct the line and run it again, once.
   - If it fails for another reason, or again, tell me which platform failed and why, from the log, and what you suggest.
     Leave the pull request open. `"${CLAUDE_SKILL_DIR}/tool.sh" cancel NAME` removes everything, but only if I say so.

At the end, in a few lines: what the tool does, the version that is here now, and the two or three commands I will use
most. If it replaces something I type every day, suggest an alias, but do not add it on your own.
