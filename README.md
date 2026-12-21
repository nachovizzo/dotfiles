# Nacho dotfiles

Managed with [chezmoi](https://www.chezmoi.io). Tested on every push, see `.github/workflows/ci.yml`.

## Installation

Needs `curl`, and `sudo` only to install missing system packages:

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)"
```

`--branch NAME` installs another branch. Linux with apt (Debian, Ubuntu) only for now.

| From             | What                                                                         |
| ---------------- | ---------------------------------------------------------------------------- |
| apt (system)     | compiler and build tools, cmake, git, zsh, tmux, ripgrep, htop, tree, xclip  |
| pixi (no root)   | Neovim with node for coc, uv, fzf: newer than the system's                   |
| uv (no root)     | Python, and ruff, ipython, black, isort, docformatter                        |

Without sudo, the install works only if the system packages are already there. Otherwise it fails and prints the
`apt-get install` line to ask an admin for.

## Python

uv, and never the system's Python, which stays for ROS 2 and apt. The default Python is 3.14, in
`~/.config/uv/.python-version`.

| To                                   | Run                                                        |
| ------------------------------------ | ---------------------------------------------------------- |
| install a Python command, like pipx  | `uv tool install ruff`                                     |
| run one without installing it        | `uvx ruff check`                                           |
| work on a project                    | `uv venv && . .venv/bin/activate`, then `pip` or `make install` |
| a script with its own dependencies   | `#!/usr/bin/env -S uv run --script`, see `ply_to_pcd`      |
| a venv on the system Python (ROS 2)  | `uv venv --python /usr/bin/python3 --system-site-packages` |

## Test

```sh
test/docker.sh ubuntu:26.04
```

Installs this clone in a fresh container, runs `test/verify.sh`, then builds kiss-icp from source and screenshots
its visualizer into `test/out/kiss-icp.png`.

## TODO

- [ ] macOS: Xcode Command Line Tools and Homebrew for the system packages, and a CI job
- [ ] kiss-icp: update `cmake.minimum-version` and `cmake.verbose` in `python/pyproject.toml` upstream. Until then
      `test/kiss-icp.sh` patches them
- [ ] Secrets: move the yadm archive to chezmoi's GPG encryption
- [ ] Fonts: install SFMono Nerd Font where there is a GUI. `home/dot_config/fonts/install_fonts.sh` is not run yet,
      and its Linux part deletes every `*.tar.gz` and `SF*` in the current directory
- [ ] Float Explorer: Settings Sync does not bring this local VS Code extension. Install it when `code` exists
- [ ] Shared accounts (robots): the install replaces `.profile`, `.zshrc` and the rest. Decide whether to keep the
      machine's own `.profile`
- [ ] Switch this Mac from yadm to chezmoi, then retire yadm
