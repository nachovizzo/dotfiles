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
if [ "$(uname -s)" = Darwin ]; then
  default_terminal() {
    osascript -l JavaScript -e 'ObjC.import("CoreServices")
      ObjC.unwrap(ObjC.castRefToObject($.LSCopyDefaultRoleHandlerForContentType($("public.unix-executable"), 0xFFFFFFFF)))'
  }
  terminal=$(default_terminal)
  # Since macOS 26 the system asks first, and in CI nobody answers
  if [ "$terminal" != com.mitchellh.ghostty ] && [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 26 ]; then
    echo "skip  Ghostty is the default terminal: macOS asks first, and still has $terminal"
  else
    check "Ghostty is the default terminal" test "$terminal" = com.mitchellh.ghostty
  fi
  caps_lock_is_escape() { hidutil property --get UserKeyMapping | tr -d ' \n' | grep -q 'Dst=30064771113;HIDKeyboardModifierMappingSrc=30064771129'; }
  check "Caps Lock is Escape" caps_lock_is_escape
fi
exit $failed
