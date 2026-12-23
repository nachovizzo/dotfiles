# Nacho's dotfiles

My terminal on any machine, with one command: macOS on Apple silicon and Ubuntu on x86 or arm64, with or without a
screen. Managed with [chezmoi](https://www.chezmoi.io). How it works and why is in [CLAUDE.md](CLAUDE.md).

## Install

<details>
  <summary> `curl` installed?</summary>
  Make sure you have `curl` installed, if you are not sure, then:

```sh
command -v curl >/dev/null || { sudo apt-get update && sudo apt-get install -y curl; }
```

</details>

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)"
```

## Every day

| To                                        | Run                                                                 |
| ----------------------------------------- | ------------------------------------------------------------------- |
| add a tool to every machine               | `/dotfiles-add NAME` in Claude Code                                 |
| add a secret to every machine             | `/dotfiles-secret NAME` in Claude Code                              |
| get the changes of another machine        | `chezmoi update`                                                    |
| see what differs, when the prompt shows ⌂ | `chezmoi diff`                                                      |
| keep a change made in `~`                 | `chezmoi re-add`, then commit it here                               |
| update the tools                          | `brew upgrade` or `pixi global update`, and `uv tool upgrade --all` |
| use the system's Python in a venv (ROS 2) | `uv venv --python /usr/bin/python3 --system-site-packages`          |

## TODO

- [ ] Float Explorer on the VS Code Marketplace. Then Settings Sync brings it, and
      `home/.chezmoiscripts/run_onchange_after_30-vscode.sh.tmpl` can go:
  - [ ] create the publisher `nachovizzo` at <https://marketplace.visualstudio.com/manage>
  - [ ] in it, add Trusted Publishing for the repo `nachovizzo/float-explorer` and the workflow `release.yml`
  - [ ] set the repo variable `MARKETPLACE=true` (`gh variable set MARKETPLACE -b true -R nachovizzo/float-explorer`)
        and tag a release
- [ ] Test the keyd configuration on a real Linux laptop. The install only brings the files to `~/.config/keyboard`, and
      [the README there](home/dot_config/keyboard/README.md) says how to put them in place
