# Nacho's dotfiles

My terminal on any machine, with one command: macOS on Apple silicon and Ubuntu on x86 or arm64, with or without a
screen. Managed with [chezmoi](https://www.chezmoi.io), and installed from nothing on all of them in
[CI](.github/workflows/ci.yml), on every pull request and every Monday.

## Install

```sh
command -v curl >/dev/null || { sudo apt-get update && sudo apt-get install -y curl; }
sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)"
```

The first line installs `curl` where it is missing, as on a new Ubuntu desktop. macOS always has it. The install needs
`sudo` only when a system package is missing. Without `sudo` it says what to ask an admin for. Then log in again. A bare
container has no `sudo` either: as root, `apt-get update && apt-get install -y curl sudo` first.

VS Code is the only thing to install by hand. Sign in to Settings Sync, and it is ready.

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

Installed too, with its `/dotfiles-add` command and [what it knows about me](home/dot_claude/CLAUDE.md). It updates
itself. On Linux it logs in with the token in the secrets, and on a Mac with the browser: with a token it has no
claude.ai connectors and no Remote Control.

## Secrets

The SSH key and the tokens of Claude and GitHub are in this repo, encrypted with [age](https://age-encryption.org). The
install asks for one password, once per machine. Without it, as in CI, everything else is installed. To add them later,
install again.

Every shell reads the `.sh` files in `~/.secrets`:

- **One machine only**: just create `~/.secrets/NAME.sh`. It never leaves the machine.
- **On every machine**: `chezmoi add --encrypt ~/.secrets/NAME.sh`, then commit it here.
- **Change one of those**: `chezmoi edit --apply ~/.secrets/NAME.sh`. Claude's token, from `claude setup-token`,
  lasts a year.

## TODO

- [ ] Float Explorer on the VS Code Marketplace. Then Settings Sync brings it, and
      `home/.chezmoiscripts/run_onchange_after_30-vscode.sh.tmpl` can go:
  - [ ] create the publisher `nachovizzo` at <https://marketplace.visualstudio.com/manage>
  - [ ] in it, add Trusted Publishing for the repo `nachovizzo/float-explorer` and the workflow `release.yml`
  - [ ] set the repo variable `MARKETPLACE=true` (`gh variable set MARKETPLACE -b true -R nachovizzo/float-explorer`)
        and tag a release
- [ ] Secrets: move what is still useful of the old yadm archive, which is only in git's history.
      `git show 9a26f47^:.local/share/yadm/archive | gpg -d | tar -t` lists it
- [ ] Shared accounts (robots): the install replaces `.profile`, `.zshrc` and the rest. Decide whether to keep the
      machine's own
- [ ] Test the keyd configuration on a real Linux laptop. The install only brings the files to `~/.config/keyboard`, and
      [the README there](home/dot_config/keyboard/README.md) says how to put them in place
