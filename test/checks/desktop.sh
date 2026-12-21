# Where there is a screen: the terminal app and its font. Elsewhere there is nothing to check
. ./lib.sh
if [ "$(uname -s)" = Darwin ]; then
  ghostty=/Applications/Ghostty.app/Contents/MacOS/ghostty fonts=$HOME/Library/Fonts
elif [ -d /usr/share/wayland-sessions ] || [ -d /usr/share/xsessions ]; then
  ghostty=/snap/bin/ghostty fonts=$HOME/.local/share/fonts
else
  exit 0
fi
check "Ghostty starts" at_most 30 "$ghostty" +version
check "the terminal font is installed" test -f "$fonts/SFMono Regular Nerd Font Complete.otf"
exit $failed
