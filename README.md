# Nacho's dotfiles

My terminal on any machine, with one command: macOS on Apple silicon and Ubuntu on x86 or arm64, with or without a
screen. Managed with [chezmoi](https://www.chezmoi.io), and installed from nothing on all of them in
[CI](.github/workflows/ci.yml), on every pull request and every Monday.

## Install

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)"
```

It needs `curl`, and `sudo` only when a system package is missing. Without `sudo` it says what to ask an admin for.
Then log in again. A bare container has no `curl`: as root, `apt-get update && apt-get install -y curl` first.

VS Code is the only thing to install by hand. Sign in to Settings Sync, and it is ready.

## What is behind the commands

| You type                             | What runs                                                                                             |
| ------------------------------------ | ----------------------------------------------------------------------------------------------------- |
| `ls`, `l`, `ll`, `tree`              | [eza](https://eza.rocks), and `ls` keeps its old flags                                                |
| `cat`                                | [bat](https://github.com/sharkdp/bat), plain text when piped                                          |
| `ag`                                 | [ripgrep](https://github.com/BurntSushi/ripgrep), with the old flags                           |
| `git diff`, `git show`, `git log -p` | [delta](https://dandavison.github.io/delta/)                                                          |
| `z dotfiles`                         | [zoxide](https://github.com/ajeetdsouza/zoxide): jumps to a folder you have been in                   |
| `x archive.tar.gz`                   | oh-my-zsh's extract: extracts anything                                                                |
| `htop`                               | [btop](https://github.com/aristocratos/btop)                                                          |
| `tldr tar`                           | [tealdeer](https://tealdeer-rs.github.io/tealdeer/): examples instead of a manual                     |
| `python`, `pipx`                     | [uv](https://docs.astral.sh/uv/)                                                                      |

New ones worth ten minutes: `lazygit` (or `lg`), `gh`, `fd`, and in the terminal Ctrl-R (history), Ctrl-T (files) and
Alt-C (folders; on a Mac, Escape and then c).
`command ls` runs the original of any of them.

## My own commands

| Command                                             | What it does                                                                |
| --------------------------------------------------- | --------------------------------------------------------------------------- |
| `ping_till_alive robot`                             | waits until a machine answers and notifies you. `-p 22` waits for a port    |
| `mount_remote`                                      | mounts a folder of another machine through SSH. It asks what, where and how |
| `create_cpp_project`                                | a C++ project in tmux that builds and runs at every save                    |
| `video`                                             | compresses, cuts, splits, speeds up and converts videos                     |
| `shrinkpdf`, `png_to_pdf`                           | smaller PDFs, and images to PDF                                             |
| `replace_word OLD NEW`                              | replaces a text in all files of a project                                   |
| `cpp_sources`, `check_includes`, `check_imports`    | list the C++ files, the includes and the Python imports                     |
| `merge_compile_commands`                            | one compile_commands.json for a ROS workspace                               |
| `run_docker_cwd IMAGE`, `run_root_docker_cwd IMAGE` | a container with the current folder inside                                  |
| `get_remote`, `open_remote`, `git bb`               | copy or open the address of the repo, list its branches                     |
| `grab FILE`, `xcopy`                                | copy a path, or any output, to the clipboard. Also over SSH                 |
| `gitignore c++`, `zip_folder`, `take`               | a .gitignore, a zip, a new folder to work in                                |

The bigger ones explain themselves with `-h`. ffmpeg, ImageMagick and Ghostscript are not installed until something needs
them: Linux downloads them on first use, and macOS prints the `brew install` line.

## Python

The system's `python3` belongs to the system: apt and ROS 2 use it, and nothing here replaces it. Everything else uses a
Python from uv, the newest one unless a project asks for another.

| To                                        | Run                                                                          |
| ----------------------------------------- | ---------------------------------------------------------------------------- |
| open a Python prompt                      | `python` or `py` (IPython): the project's in a project, the newest elsewhere |
| start a project                           | `uv init`, then `uv add numpy`                                               |
| work on someone else's project            | `uv venv && . .venv/bin/activate`, then `pip install -e .`                   |
| install a Python command                  | `uv tool install NAME`, or `uvx NAME` to run it once                         |
| write a script with its own dependencies  | `#!/usr/bin/env -S uv run --script` in its first line                        |
| use the system's Python in a venv (ROS 2) | `uv venv --python /usr/bin/python3 --system-site-packages`                   |

## Change something

- **Add a tool**: `/dotfiles-add NAME` in [Claude Code](https://code.claude.com). It finds the tool for every platform,
  tests it, opens a pull request, waits for CI, merges it and installs it. By hand, it is one line in
  [tools.toml](home/.chezmoidata/tools.toml).
- **Change a config**: edit it here, then `chezmoi diff` shows what would change in `~`, and `chezmoi apply` does it.
- **Changed a file in `~` instead**: the prompt says `dotfiles` while `~` differs from this repo. `chezmoi status`
  lists the files, `chezmoi diff` shows how they differ, `chezmoi re-add` copies your changes here, and
  `chezmoi apply` undoes them.
- **Get the changes of another machine**: `chezmoi update`.
- **Update the tools**: `brew upgrade` on macOS, `pixi global update` on Linux, and `uv tool upgrade --all` on both.
  Installing again never upgrades anything.
- **One machine only**: `~/.zshrc_local` and `~/.config/git/local` are not in this repo.

## Test

```sh
test/docker.sh ubuntu:26.04          # installs in a clean container, then checks everything
test/docker.sh --shell ubuntu:26.04  # the same, then opens a shell there to try things
test/macos.sh                        # on a Mac, in a throwaway home folder
test/verify.sh nvim                  # only the checks, or some of them, on an installed machine
```

## Claude Code

Not part of the install, because it is over 300 MB. To get it: `curl -fsSL https://claude.ai/install.sh | bash`. Its
`/dotfiles-add` command and [what it knows about me](home/dot_claude/CLAUDE.md) come with the dotfiles.

## TODO

- [ ] Try both systems on a real screen, in virtual machines. CI covers the rest. To look at there:
  - [ ] a new Mac without Homebrew or the Command Line Tools. CI's Macs have both
  - [ ] logging in from the desktop, the clipboard, and the font and icons in Ghostty, Neovim and VS Code
  - [ ] VS Code after Settings Sync
  - [ ] ROS 2 on Ubuntu arm64: build and run a workspace next to uv's Python and cmake
- [ ] Float Explorer on the VS Code Marketplace. Then Settings Sync brings it, and
      `home/.chezmoiscripts/run_onchange_after_30-vscode.sh.tmpl` can go:
  - [ ] create the publisher `nachovizzo` at <https://marketplace.visualstudio.com/manage>
  - [ ] in it, add Trusted Publishing for the repo `nachovizzo/float-explorer` and the workflow `release.yml`
  - [ ] set the repo variable `MARKETPLACE=true` (`gh variable set MARKETPLACE -b true -R nachovizzo/float-explorer`)
        and tag a release
- [ ] Check the font, SFMono Nerd Font: that Ghostty, Neovim and VS Code's terminal use it, and that the icons in
      Neovim, eza and the prompt show up instead of empty boxes
- [ ] Secrets: move the old yadm archive to chezmoi's encryption. `gpg -d .local/share/yadm/archive | tar -t` lists it
- [ ] Machines without sudo rights: today the first step stops the whole install when an apt package is missing.
      Maybe install everything that does not need sudo (pixi and uv), and fail at the end with the apt line. zsh,
      less, xclip, curl and openssh could come from pixi; the C++ toolchain, fuse3 and tmuxinator only from apt
- [ ] Shared accounts (robots): the install replaces `.profile`, `.zshrc` and the rest. Decide whether to keep the
      machine's own
