# Nacho's dotfiles

My terminal on any machine, with one command: macOS on Apple silicon and Ubuntu on x86 or arm64, with or without a
screen. Managed with [chezmoi](https://www.chezmoi.io). How it works and why is in [CLAUDE.md](CLAUDE.md).

## Install

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)"
```

<details>
<summary><b>curl</b> not installed?</summary>

```sh
command -v curl >/dev/null || { sudo apt-get update && sudo apt-get install -y curl; }
```

</details>

## Every day

| To                                        | Run                                                                 |
| ----------------------------------------- | ------------------------------------------------------------------- |
| get a command from plain words            | `Cmd+I`, or `Alt+I` on Linux                                        |
| practice my keys in VS Code               | `keys_tutor`                                                        |
| add a tool to every machine               | `/dotfiles-add NAME` in Claude Code                                 |
| add a secret to every machine             | `/dotfiles-secret NAME` in Claude Code                              |
| get the changes of another machine        | `chezmoi update`                                                    |
| see what differs, when the prompt shows ⌂ | `chezmoi diff`                                                      |
| keep a change made in `~`                 | `chezmoi re-add`, then commit it here                               |
| update the tools                          | `brew upgrade` or `pixi global update`, and `uv tool upgrade --all` |
| use the system's Python in a venv (ROS 2) | `uv venv --python /usr/bin/python3 --system-site-packages`          |

## TODO

- [ ] Test the keyd configuration on a real Linux laptop. The install only brings the files to `~/.config/keyboard`, and
      [the README there](home/dot_config/keyboard/README.md) says how to put them in place
