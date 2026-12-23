---
name: dotfiles_secret
description: Adds a secret (an API key, a token, a credentials file) to my dotfiles, encrypted, so that every machine gets it. Never sees the secret itself.
argument-hint: <name, such as aws>
disable-model-invocation: true
---

Add this secret to my dotfiles: $ARGUMENTS

Never see the secret: do not ask me to paste it here, and do not print, read or decrypt a file that has it. If I paste
one anyway, tell me to replace it with a new one.

1. Choose the file, and tell me if it exists already:
   - Environment variables: `~/.secrets/NAME.sh`, with `export` lines. Every shell reads it.
   - A program's own file, such as `~/.aws/credentials`, when it does not read variables.
   - Not what a login makes and renews on its own, such as `~/.aws/sso/cache`: it expires. For AWS SSO, only
     `~/.aws/config` is worth adding, and each machine runs `aws sso login`.
2. Give me one command to run in another terminal, `(umask 077; mkdir -p FOLDER; nvim FILE)`, with the lines to write in
   the file and a placeholder for each secret. Say where to get them, with as few permissions as they need. Then wait
   until I say that it is done.
3. In the repo, the folder that `chezmoi execute-template '{{ .chezmoi.workingTree }}'` prints:
   - Check the names without the values: `sed 's/=.*/=<hidden>/' FILE`, only for a file of `export` lines.
   - `chezmoi add --encrypt FILE`. The new file must have `encrypted_` in its name and start with
     `-----BEGIN AGE ENCRYPTED FILE-----`.
   - Outside `~/.ssh` and `~/.secrets`, add its path to the first block of `home/.chezmoiignore`, which skips the secrets
     on machines without the key. Without that, the install fails there.
4. The repo is public, so ask me before you commit and push. Stage only these files, by name.

At the end, in a few lines: the variables or the file that are there now, that the other machines get it with
`chezmoi update`, and when it expires, if it does.
