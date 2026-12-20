# Nacho dotfiles

Managed with [chezmoi](https://www.chezmoi.io). Tested on every push, see `.github/workflows/ci.yml`.

## Installation

Needs only `curl`, no root:

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)" -- --profile minimal
```

| Profile   | For                                    | Installs                                                       |
| --------- | -------------------------------------- | -------------------------------------------------------------- |
| `minimal` | robots and remote machines, no root    | dotfiles, Neovim with coc, zsh, tmux, git, fzf, rg, htop, tree |
| `dev`     | workstation, not ready yet             |                                                                |

Without `--profile`, the install asks. `--branch NAME` installs another branch.

## Test

```sh
test/docker.sh ubuntu:26.04 minimal
```

## TODO

- [ ] `dev` profile: Homebrew on macOS and Linux, after pixi in `PATH` on Linux so that ROS 2 keeps the system
      Python. Brewfile from the old package lists (in git history: `.config/yadm/packages`)
- [ ] Neovim: nvim-treesitter is installed but never set up (no parsers), and telescope never loads the
      fzf-native extension it builds. Configure both or remove them
- [ ] `dev`: change the login shell to zsh (chsh)
- [ ] CI: `dev` on macOS, Linux x86_64 and Linux arm64
- [ ] Secrets: move the yadm archive to chezmoi's GPG encryption, `dev` only
- [ ] Fonts: install SFMono Nerd Font on `dev` with a GUI. `home/dot_config/fonts/install_fonts.sh` is not run yet,
      and its Linux part deletes every `*.tar.gz` and `SF*` in the current directory
- [ ] Float Explorer: Settings Sync does not bring this local VS Code extension. Install it on `dev` when `code`
      exists
- [ ] `minimal` on shared accounts (robots): it replaces `.profile`, `.zshrc` and the rest. Decide whether to keep
      the machine's own `.profile`
- [ ] Switch this Mac from yadm to chezmoi, then retire yadm
