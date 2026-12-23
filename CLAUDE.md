# Dotfiles

Managed with [chezmoi](https://www.chezmoi.io). Only `home/` is installed into `$HOME` (see `.chezmoiroot`), so this
file, the README, the tests and CI stay out of it.

## Philosophy

- One command on a new machine, macOS or Linux, installs and configures everything I use daily in the terminal.
- It must work without a screen, for example in a Docker container or over SSH, and never need an app, its files or its
  folders. Where there is a screen, it also brings the terminal app and its font. Only VS Code is installed by hand.
- Small. A ready-made tool beats our own code, a tool's default beats a setting, and what nobody uses gets deleted.
- The commands and keys stay as they are when the tool behind them changes.

## Design decisions

- **One list of tools**: `home/.chezmoidata/tools.toml`. The Brewfile, pixi's manifest, the apt and uv installs and the
  checks are all made from it, so a tool cannot be on one system and missing on another by accident.
- **One setup, all or nothing.** No profiles. Differences only where the system or a screen forces them.
- **Fail loudly**: a step that fails must fail the install. No `|| true`. Only what needs a screen may be missing,
  with a message.
- **Newest versions, without root.** On Linux the tools come from pixi (conda-forge), and only these from apt:
  - the C++ toolchain: what it builds must match the system's libraries, and ROS 2 is built with it
  - zsh, because a login shell must be in `/etc/shells`, and a few tools that conda-forge does not have
- **pixi** gives each tool its own environment and exposes only its command, so no other python, node or perl lands in
  `PATH`. A tool that starts a shell (tmux, lazygit) would pass its environment on, so `.zshenv` takes it out again.
- **cmake and ninja are uv tools on Linux** (Kitware's own builds from PyPI). Not pixi's cmake: when a library is missing
  from the system, it silently uses the copy in its own environment instead of failing. Tested; Kitware's does not.
- **macOS: Homebrew.** It is on every Mac of mine anyway. Its installer also brings the Command Line Tools, the
  toolchain. The install only adds what is missing and never upgrades. Not Homebrew on Linux: it needs root, and puts its
  own python3 in `PATH` before the system's, which ROS 2 needs.
- **Python: the system's for the system, uv for everything of mine.** Nothing of ours may shadow `python3` on Linux.
  Everything else gets a Python that uv downloads (`only-managed` in `~/.config/uv/uv.toml`). In zsh, `python` is
  `uv run python`. Python commands are uv tools. Never `pip install` outside a venv.
- **zsh with oh-my-zsh, all of it in `~/.config/zsh`** (`ZDOTDIR` and `$ZSH_CUSTOM`). `~/.zshenv` only points there.
  `~/.profile` is the environment of every shell (plain sh), and `~/.aliases` the aliases, which bash reads too. In
  `~/.config/zsh`: `.zshenv` reads `~/.profile` and adds what only zsh needs, `.zprofile` reads it again on macOS, whose
  `/etc/zprofile` puts the system's folders first in `PATH`, `.zshrc` sets up oh-my-zsh, which loads the `*.zsh` files
  there (the functions that change the current shell), the themes and the extra plugins.
  The prompt is starship's (`~/.config/starship.toml`), through its oh-my-zsh plugin. The fwalch themes stay.
  Everything else is a script in `~/.local/bin`, which must work from any shell and on both systems.
- **Neovim uses what it has built in** (0.12 or newer): language servers, completion and the plugin manager. No node and
  no plugins that need building. The plugins are at the revisions in `nvim-pack-lock.json`, and the install step checks
  that they really are.
- **One theme, Xcode's**: Ghostty comes with the colors of
  [vim-colors-xcode](https://github.com/lunacookies/vim-colors-xcode), so Neovim blends into it. Always the high
  contrast ones, light or dark as the system. Neovim follows the terminal's background, and the rest (prompt, tmux, eza,
  bat, delta) uses its 16 colors. `Space l` and `Space d` in Neovim switch the terminal's window too, with escape codes.
- **Big programs that few scripts need** (ffmpeg, ImageMagick, Ghostscript) are not in the list. The scripts call them
  through `on_demand`.
- **Downloads** that are not tools (oh-my-zsh and its plugins, the gdb dashboard, the font) are in `home/.chezmoiexternal.toml`.
- **Templates only where systems differ.** To skip a whole file on one system, use `home/.chezmoiignore`.

## VS Code

- Installed by hand on each computer. Settings Sync brings the settings, keybindings, snippets and extensions, so none of
  them is tracked here.
- Whatever needs VS Code runs only where the `code` command exists, and is skipped silently elsewhere.
- `home/dot_config/nvim-vscode` is the Neovim config used inside VS Code. It shares
  `lua/options.lua` and `lua/keys.lua` with `home/dot_config/nvim`, so check both when changing those. The keybindings in
  VS Code call `left_side`, so that name has to stay.
- Float Explorer is in [its own repo](https://github.com/nachovizzo/float-explorer).

## Layout

- `install.sh`: the entry point. Installs chezmoi into `~/.local/bin`, then runs `chezmoi init --apply`.
- `home/.chezmoiscripts/`: the install steps, in the order of their numbers. Each runs again when its content changes.
- `test/verify.sh`: checks an installed machine, with every file in `test/checks/` at the same time.
- `test/docker.sh` and `test/macos.sh`: a clean install, then `verify.sh`. CI runs both.
- `home/dot_claude`: my Claude Code setup. `/dotfiles-add` adds a tool and tests it on every platform,
  and `/dotfiles-secret` adds an encrypted secret.
- `home/.key.txt.age`: the age key of every encrypted file, behind a password. `install.sh` asks for it and puts the key
  in `~/.config/chezmoi/key.txt`. Without that file `.chezmoiignore` skips the secrets, so tests and CI need no password.

## Working on this repo

- Test every change in a clean container before committing: `test/docker.sh ubuntu:26.04`. It installs the files git
  would commit, uncommitted changes included. `DOCKER_PLATFORM=linux/amd64` for x86. On a Mac, also `test/macos.sh`.
- When something broke and no check noticed, add one in `test/checks/`.
- The repo is in `~/.local/share/dotfiles` on every machine, this Mac included. Edits there are not live until
  `chezmoi apply`: run it on the real home only when asked.
- The repo is public: no server names, users or keys, unless encrypted (`chezmoi add --encrypt`). They go in
  `~/.zshrc_local` or `~/.secrets`.
- Never commit `pip.conf`, it contains credentials. Stage files by name, not whole folders.
- Pending work is in the TODO list in `README.md`.
