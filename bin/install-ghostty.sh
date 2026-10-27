#!/usr/bin/env bash
#
# Ghostty as the default terminal on Omarchy 4: install it, stow the config,
# make it the xdg-terminal-exec default, and clear the 3.x-era leftovers.
#
# Omarchy 4 already ships the preload service (app-com.mitchellh.ghostty.service,
# `--gtk-single-instance=true --initial-window=false`) and a desktop entry that
# forwards every launch to that instance, so neither needs anything from us.
# The old local desktop entry with `+new-window` is actively harmful now: with
# an app id (`omarchy-launch-tui --app-id=...`) that action targets a
# nonexistent instance and nothing opens.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
LEGACY_DESKTOP="${HOME}/.local/share/applications/com.mitchellh.ghostty.desktop"

# shellcheck source=dotfiles-stow.sh
. "${SCRIPT_DIR}/dotfiles-stow.sh"

if command -v ghostty >/dev/null 2>&1; then
  echo "Ghostty already installed."
elif command -v omarchy-install-terminal >/dev/null 2>&1; then
  omarchy-install-terminal ghostty
else
  sudo pacman -S --needed --noconfirm ghostty
fi

# quit-after-last-window-closed = false lives in the stowed config, so the
# preload instance survives the last window closing.
stow_pkg ghostty

if [ -e "$LEGACY_DESKTOP" ]; then
  rm -f "$LEGACY_DESKTOP"
  command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "${HOME}/.local/share/applications" 2>/dev/null || true
  echo "Removed legacy ${LEGACY_DESKTOP} (+new-window)."
fi

command -v omarchy-default-terminal >/dev/null 2>&1 && omarchy-default-terminal ghostty >/dev/null 2>&1 || true
systemctl --user enable app-com.mitchellh.ghostty.service >/dev/null 2>&1 || true

echo "Done: Ghostty is the default terminal; preload service is Omarchy's own."
