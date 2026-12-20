# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/ivizzo/.docker/bin"
# End of Docker Desktop section.

# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists.
# see /usr/share/doc/bash/examples/startup-files for examples.
# the files are located in the bash-doc package.

# the default umask is set in /etc/profile; for setting the umask
# for ssh logins, install and configure the libpam-umask package.
#umask 022

# if running bash
if [ -n "$BASH_VERSION" ]; then
    # include .bashrc if it exists
    if [ -f "$HOME/.bashrc" ]; then
        . "$HOME/.bashrc"
    fi
fi

# set PATH so it includes user's private bin if it exists
if [ -d "$HOME/bin" ]; then
    PATH="$HOME/bin:$PATH"
fi

# set PATH so it includes user's private bin if it exists
if [ -d "$HOME/.local/bin" ]; then
    PATH="$HOME/.local/bin:$PATH"
fi

if ([[ ! -n "$ZSH_VERSION" ]] &&         # if not already running zsh
    [[ -f /.dockerenv ]]) &&             # and inside a docker environment
    command -v zsh >/dev/null 2>&1; then # and zsh exists
    export SHELL=$(which zsh)
    exec "$SHELL" -l
fi
