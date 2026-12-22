# The installed files are the repo's, and installing again changes nothing
. ./lib.sh
check "files match the repo" chezmoi verify
check "installing again changes nothing" quiet chezmoi apply --no-tty
exit $failed
