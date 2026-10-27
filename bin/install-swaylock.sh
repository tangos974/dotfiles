#!/bin/sh
# Installs swaylock (upstream — supports ext-session-lock-v1, unlike the
# unmaintained swaylock-effects fork) plus grim/imagemagick for the
# blurred-screenshot background, and stows the swaylock config package.
# The actual hyprlock -> swaylock switch lives in the omarchy-system-lock
# override (omarchy-bin package).

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

# shellcheck source=dotfiles-stow.sh
. "$SCRIPT_DIR/dotfiles-stow.sh"

if command -v swaylock >/dev/null 2>&1; then
  echo "swaylock already installed — skipping package install."
else
  yay -S --noconfirm --needed swaylock grim imagemagick
fi

stow_pkg swaylock
