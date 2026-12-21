# Dotfiles

Managed with [chezmoi](https://www.chezmoi.io). Only `home/` is installed into `$HOME` (see `.chezmoiroot`), so this
file, the README, the tests and CI stay out of it.

## Philosophy

- One command on a new machine, macOS or Linux, installs and configures everything I use daily in the terminal.
- The bootstrap must work without a GUI, for example in a Docker container or over SSH.
- GUI apps are installed by hand. The bootstrap must never need them, their files, or their directories.

## Design decisions

- **chezmoi, not yadm**: templates, scripts that run when their inputs change and externals replace the
  old bootstrap scripts. It is a single binary, so it installs without root.
- **One setup, all or nothing.** No profiles. Differences only where the OS or a GUI forces them.
- **Newest versions**: on Linux, every tool comes from pixi (conda-forge, no root), which is newer than apt, with two
  exceptions that come from the system's packages (apt):
  - the build toolchain (compiler, make, pkg-config): what it builds must match the system's libraries, and ROS 2
    is built with it.
- **cmake and ninja are uv tools on Linux** (Kitware's self-contained builds from PyPI): the newest, without root. Not
  pixi's cmake: when a library is missing from the system, it silently uses the copy in its own environment
  (curl, OpenSSL...) instead of failing. Tested; Kitware's does not. apt's cmake stays in `/usr/bin` as a fallback.
  - zsh, because a login shell must be in `/etc/shells`, and a few tools that are the same version everywhere
- **macOS: Homebrew instead of pixi.** It is on every Mac of mine anyway, so pixi would only duplicate it. The list is
  `home/dot_Brewfile`; a new tool goes there and in `pixi-global.toml`. It includes cmake and ninja.
  Homebrew's installer also installs the Xcode Command Line Tools, the toolchain. The install never upgrades what is already there.
  Not Homebrew on Linux too:
  it needs root for its prefix, and puts its whole `bin` in `PATH`, dependencies like python3 included, before the
  system's that ROS 2 needs.
  `.zprofile` puts Homebrew first in `PATH` again, because macOS changes the order in login shells.
- **On Linux, apt is the only step that needs root**, and only when a package is missing. Without sudo and with packages
  missing, the install fails and says what to ask an admin for.
- **pixi** gives each tool its own environment and exposes only its command, so nothing else (python, node) lands
  in `PATH`.
- **Neovim** has every plugin and coc extension. On Linux it comes from pixi with node, a C
  in its own environment. `~/.local/bin/nvim` runs it without activating that environment, so node does not
  reach `PATH`, not even in `:terminal`. coc gets node's full path in `plugin/coc/config.vim`. No plugins that
  need building.
- **Python: the system's for the system, uv for everything of mine.** The system `python3` stays first in `PATH`
  on Linux, for apt and ROS 2, and nothing of ours may shadow it. Everything else gets a Python that uv downloads
  (`only-managed` in `~/.config/uv/uv.toml`), the newest one unless a project says otherwise. Each project has its
  own venv and Python version (`uv sync`, `uv venv`). In zsh, `python` is `uv run python`: the project's inside a
  project or venv, the newest elsewhere. Python commands are `uv tool install` (pipx's job). Scripts declare their
  dependencies inline (`#!/usr/bin/env -S uv run --script`). Never `pip install` outside a venv.
  `UV_VENV_SEED` puts pip in every venv.
- **Downloads** (oh-my-zsh, zsh plugins) are chezmoi externals, in `home/.chezmoiexternal.toml`.
- **Templates only where systems differ.** Prefer `.chezmoiignore` to skip a whole file over
  templating its content.
- **Fail loudly**: a step that fails must fail the install. No `|| true`. Tools that report errors but exit 0
  (vim-plug) get their output checked.

## VS Code

- Installed by hand on each computer. Settings Sync brings the settings, keybindings, snippets and extensions.
- Do not track `settings.json`, `keybindings.json` or an extension list here.
- If something ever does need a VS Code file, use it only when it exists, and skip it silently otherwise. It is in
  `~/Library/Application Support/Code/User` on macOS and `~/.config/Code/User` on Linux.
- `home/dot_config/nvim-vscode` is the Neovim config used inside VS Code. It loads files from
  `home/dot_config/nvim`, so check both when changing either.

## Layout

- `install.sh`: the entry point. Installs chezmoi into `~/.local/bin`, then runs `chezmoi init --apply`.
- `home/.chezmoi.toml.tmpl`: chezmoi's config. `home/.chezmoiignore`: files skipped per OS.
- `home/.chezmoiscripts/run_onchange_before_10-system-packages.sh`: the apt packages, and zsh as
  login shell. On macOS, Homebrew.
- `home/.chezmoiscripts/`: install steps. `run_onchange_` scripts run again when the hash in their comment changes.
- `home/dot_pixi/manifests/pixi-global.toml`: the tools on Linux. `home/dot_Brewfile`: the tools on macOS.
- `home/.chezmoiscripts/run_onchange_after_30-python-tools.sh`: the Python tools.
- `test/docker.sh`: the install in a fresh container, then `test/verify.sh`, its checks. CI runs it.
- `test/macos.sh`: the same on a Mac, in a throwaway home folder. CI runs it too.
- `.config/yadm/encrypt` and `.local/share/yadm/archive`: the old yadm secrets, not installed. To be moved to
  chezmoi encryption.

## Working on this repo

- Test every change in a fresh container before committing: `test/docker.sh ubuntu:26.04`. It installs the files
  git would commit, uncommitted changes included. `DOCKER_PLATFORM=linux/amd64` for x86_64.
  On a Mac, also `test/macos.sh`. They can run at the same time.
- When a check is missing for something that broke, add it to `test/verify.sh`.
- This Mac's home is installed from this clone (`sourceDir`). Edits here are not live until `chezmoi apply`: run it on
  the real home only when asked. Never `yadm pull`, it would bring the old files back.
- Never commit `pip.conf`, it contains credentials. Stage files by name, not whole directories.
- Pending work is in the TODO list in `README.md`.
