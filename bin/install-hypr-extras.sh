#!/bin/sh
# Pieces the Hyprland Lua config expects that Omarchy 4 does not ship:
#   - split-monitor-workspaces (pure Lua) in ~/.config/hypr/plugins, required
#     by hypr/.config/hypr/workspaces.lua for per-monitor workspace numbering.
#   - hypridle, used only for the idle suspend-then-hibernate step
#     (hypr/.config/hypr/hypridle.conf); the Omarchy shell owns screensaver
#     and lock timings in ~/.config/omarchy/shell.json.

set -e

PLUGIN_DIR="$HOME/.config/hypr/plugins/split-monitor-workspaces"
if [ -d "$PLUGIN_DIR/.git" ]; then
  git -C "$PLUGIN_DIR" pull -q --ff-only || true
else
  mkdir -p "$(dirname "$PLUGIN_DIR")"
  git clone -q https://github.com/zjeffer/split-monitor-workspaces "$PLUGIN_DIR"
fi

if ! command -v hypridle >/dev/null 2>&1; then
  sudo pacman -S --needed --noconfirm hypridle
fi

command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
echo "Done: split-monitor-workspaces plugin + hypridle."
