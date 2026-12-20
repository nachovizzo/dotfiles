# Dotfiles

Managed with [chezmoi](https://www.chezmoi.io). Only `home/` is installed into `$HOME` (see `.chezmoiroot`), so this
file, the README, the tests and CI stay out of it.

## Philosophy

- One command on a new machine, macOS or Linux, installs and configures everything I use daily in the terminal.
- The bootstrap must work without a GUI, for example in a Docker container or over SSH.
- GUI apps are installed by hand. The bootstrap must never need them, their files, or their directories.

## Design decisions

- **chezmoi, not yadm**: templates, scripts that run when their inputs change, externals and profiles replace the
  old bootstrap scripts. It is a single binary, so it installs without root.
- **Two profiles**, asked once by `chezmoi init` and stored in `~/.config/chezmoi/chezmoi.toml`:
  - `minimal`: dotfiles plus shell tools, no root, for robots and remote machines. Never installs secrets.
  - `dev`: full workstation. Not built yet.
- **Packages**: pixi installs the `minimal` tools from conda-forge into `~/.pixi`, without root. Each tool has its own
  environment and only its command is exposed, so nothing else (python) lands in `PATH`.
- **Neovim is the same in both profiles**, with every plugin and coc extension. It comes from pixi with node, a C
  in its own environment. `~/.local/bin/nvim` runs it without activating that environment, so node does not
  reach `PATH`, not even in `:terminal`. coc gets node's full path in `plugin/coc/config.vim`. No plugins that
  need building.
- **Python: uv, never the system's.** `~/.config/uv/uv.toml` sets `only-managed`, so tools, projects and scripts
  get a Python that uv downloads. The system `python3` stays first in `PATH` on Linux, for ROS 2 and apt; nothing
  of ours may shadow it. Python commands are `uv tool install` (pipx's job), scripts declare their dependencies
  inline (`#!/usr/bin/env -S uv run --script`). Never `pip install`.
- **Downloads** (oh-my-zsh, zsh plugins) are chezmoi externals, in `home/.chezmoiexternal.toml`.
- **Templates only where profiles or systems differ.** Prefer `.chezmoiignore` to skip a whole file over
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
- `home/.chezmoi.toml.tmpl`: asks the profile. `DOTFILES_PROFILE` answers it without a terminal.
- `home/.chezmoiignore`: which files each profile skips.
- `home/.chezmoiscripts/`: install steps. `run_onchange_` scripts run again when the hash in their comment changes.
- `home/dot_pixi/manifests/pixi-global.toml.tmpl`: the pixi tools. Neovim and uv in both profiles.
- `home/.chezmoiscripts/run_onchange_after_30-python-tools.sh`: the Python tools.
- `test/docker.sh` and `test/verify.sh`: the install in a clean container, and its checks. CI runs both.
- `.config/yadm/encrypt` and `.local/share/yadm/archive`: the old yadm secrets, not installed. To be moved to
  chezmoi encryption.

## Working on this repo

- Test every change in a clean container before committing: `test/docker.sh ubuntu:26.04 minimal`. It installs the
  clone as it is on disk, uncommitted changes included. Add `DOCKER_PLATFORM=linux/amd64` for x86_64.
- When a check is missing for something that broke, add it to `test/verify.sh`.
- Never run `chezmoi apply` against this Mac's home while it still uses yadm.
- Never commit `pip.conf`, it contains credentials. Stage files by name, not whole directories.
- Pending work is in the TODO list in `README.md`.
