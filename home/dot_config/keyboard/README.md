# Keyboard and touchpad on Linux laptops

The dotfiles only bring these files, because putting them in place needs root.

- `keyd.conf`, for [keyd](https://github.com/rvaiya/keyd): Caps Lock is Escape when tapped, and turns h, j, k, l into
  arrows when held

  ```sh
  sudo cp ~/.config/keyboard/keyd.conf /etc/keyd/default.conf && sudo keyd reload
  ```

- `local-overrides.quirks`: with keyd, the touchpad stays on while typing (seen on a Dell XPS 15), because libinput takes
  keyd's keyboard for an external one. This tells it otherwise, see
  [the explanation](https://linuxtouchpad.org/libinput/2022/05/07/disable-while-typing.html)

  ```sh
  sudo mkdir -p /etc/libinput && sudo cp ~/.config/keyboard/local-overrides.quirks /etc/libinput/
  ```
