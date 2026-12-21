# Nacho dotfiles

Managed with [chezmoi](https://www.chezmoi.io). Tested on every push, see `.github/workflows/ci.yml`.

## Installation

On Linux with apt (Debian, Ubuntu) and macOS on Apple silicon. Needs `curl`, and `sudo` only to install missing
system packages:

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)"
```

`--branch NAME` installs another branch.

| From             | What                                                                  |
| ---------------- | --------------------------------------------------------------------- |
| **Linux**        |                                                                       |
| apt (system)     | build toolchain (gcc, make, pkg-config), zsh, curl, unzip, xclip, xsel |
| pixi (no root)   | everything else, newer than apt: Neovim with node, git, tmux, fzf, rg, htop, tree, uv |
| uv (no root)     | Python, and ruff, black, isort, docformatter, cmake, ninja            |
| **macOS**        |                                                                       |
| Homebrew         | itself and the Xcode Command Line Tools if missing, and the same tools as pixi, plus cmake and ninja (`~/.Brewfile`) |
| uv               | Python, and ruff, black, isort, docformatter                          |

The install only adds missing tools. To update them: `brew upgrade` on macOS, `pixi global update` on Linux, and
`uv tool upgrade --all` on both.

On Linux without sudo, the install works only if the system packages are already there. Otherwise it fails and prints the
`apt-get install` line to ask an admin for.

## Python

The system's `python3` is for the system: apt and ROS 2 use it, and nothing here replaces it in `PATH`. Everything
else uses a Python from uv, the newest one unless a project asks for another.

| To                                   | Run                                                        |
| ------------------------------------ | ---------------------------------------------------------- |
| a Python prompt                      | `python` or `py` (ipython): the project's in a project, the newest elsewhere |
| start a project                      | `uv init`, then `uv add numpy`. Its venv and Python version are its own |
| work on someone else's project       | `uv venv && . .venv/bin/activate`, then `pip install -e .` or `make install` |
| install a Python command, like pipx  | `uv tool install ruff`                                     |
| run one without installing it        | `uvx ruff check`                                           |
| a script with its own dependencies   | `#!/usr/bin/env -S uv run --script`, see `ply_to_pcd`      |
| a venv on the system Python (ROS 2)  | `uv venv --python /usr/bin/python3 --system-site-packages` |

## Change something

Edit the files here, then `chezmoi diff` to see what would change in `~`, and `chezmoi apply` to do it.

## Test

```sh
test/docker.sh ubuntu:26.04  # Linux, in a fresh container as a user with sudo
test/macos.sh                # macOS, in a throwaway home folder: the real one is not touched. Stops if Homebrew lacks a tool
```

Both install this clone as it is on disk, then run `test/verify.sh`.

## TODO

- [ ] Test both setups in virtual machines with a GUI, macOS and Ubuntu desktop. The terminal side is already tested
      in Docker and CI. To check there:
  - [ ] a new macOS without Homebrew or the Command Line Tools. CI's Macs already have both
  - [ ] the login shell after logging in from the desktop, and the clipboard (`xcopy`, Neovim)
  - [ ] fonts and icons in the terminal, Neovim and VS Code
  - [ ] VS Code with Settings Sync, `nvim-vscode` and Float Explorer
  - [ ] ROS 2 on Ubuntu arm64: build and run a workspace next to uv's Python and cmake
- [ ] Secrets: move the yadm archive to chezmoi's GPG encryption
- [ ] Fonts: install SFMono Nerd Font where there is a GUI. `home/dot_config/fonts/install_fonts.sh` is not run yet,
      and its Linux part deletes every `*.tar.gz` and `SF*` in the current directory
- [ ] Float Explorer: Settings Sync does not bring this local VS Code extension. Install it when `code` exists
- [ ] Shared accounts (robots): the install replaces `.profile`, `.zshrc` and the rest. Decide whether to keep the
      machine's own `.profile`
- [ ] Retire yadm, once the secrets are moved: merge this branch into `main`, then delete yadm's leftovers in `~`
      (`.config/yadm`, `.local/share/yadm`, `.dotfiles`, `.github`, `README.md`). Until then, no `yadm pull`: it would
      bring the old files back
