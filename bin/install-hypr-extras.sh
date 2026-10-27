#!/bin/sh
# Pieces the Hyprland Lua config expects that Omarchy 4 does not ship:
#   - hypridle, used only for the idle suspend-then-hibernate step
#     (hypr/.config/hypr/hypridle.conf); the Omarchy shell owns screensaver
#     and lock timings in ~/.config/omarchy/shell.json.

set -e

if ! command -v hypridle >/dev/null 2>&1; then
  sudo pacman -S --needed --noconfirm hypridle
fi

command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
echo "Done: hypridle."
