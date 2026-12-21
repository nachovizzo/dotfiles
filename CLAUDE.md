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
- **System packages from apt**: the compiler and build tools must match the system's libraries (ROS 2 is built
  with them), so never a compiler from pixi or Homebrew. The only step that needs root, and only when a package
  is missing. Without sudo and with packages missing, the install fails and says what to ask an admin for.
- **pixi** (conda-forge, no root) only for tools that must be newer than the system's: Neovim with node, uv, fzf.
  Each has its own environment and only its command is exposed, so nothing else (python, node) lands in `PATH`.
- **Neovim** has every plugin and coc extension. It comes from pixi with node, a C
  in its own environment. `~/.local/bin/nvim` runs it without activating that environment, so node does not
  reach `PATH`, not even in `:terminal`. coc gets node's full path in `plugin/coc/config.vim`. No plugins that
  need building.
- **Python: uv, never the system's.** `~/.config/uv/uv.toml` sets `only-managed`, so tools, projects and scripts
  get a Python that uv downloads. The system `python3` stays first in `PATH` on Linux, for ROS 2 and apt; nothing
  of ours may shadow it. Python commands are `uv tool install` (pipx's job), scripts declare their dependencies
  inline (`#!/usr/bin/env -S uv run --script`). Never `pip install` outside a venv. The default Python
  (`~/.config/uv/.python-version`) is the newest one the packages I use have wheels for, not the newest.
  `UV_VENV_SEED` puts pip in every venv, for Makefiles that call it.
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
- `home/.chezmoiscripts/run_onchange_before_10-system-packages.sh`: the apt packages, and zsh as login shell.
- `home/.chezmoiscripts/`: install steps. `run_onchange_` scripts run again when the hash in their comment changes.
- `home/dot_pixi/manifests/pixi-global.toml`: the pixi tools.
- `home/.chezmoiscripts/run_onchange_after_30-python-tools.sh`: the Python tools.
- `test/docker.sh`: the install in a fresh container, then `test/verify.sh` (its checks) and `test/kiss-icp.sh`
  (the acceptance test: kiss-icp builds from source with `make install` and its visualizer draws). CI runs it.
- `.config/yadm/encrypt` and `.local/share/yadm/archive`: the old yadm secrets, not installed. To be moved to
  chezmoi encryption.

## Working on this repo

- Test every change in a fresh container before committing: `test/docker.sh ubuntu:26.04`. It installs the files
  git would commit, uncommitted changes included. `DOCKER_PLATFORM=linux/amd64` for x86_64, `SKIP_KISS_ICP=1`
  for a quicker run. Look at `test/out/kiss-icp.png`.
- When a check is missing for something that broke, add it to `test/verify.sh`.
- Never run `chezmoi apply` against this Mac's home while it still uses yadm.
- Never commit `pip.conf`, it contains credentials. Stage files by name, not whole directories.
- Pending work is in the TODO list in `README.md`.
