#!/bin/sh
# Keyboard layouts (gb-intl / us / fr) routed through fcitx5.
#
# Why fcitx5: its virtual keyboard claims main:true in Hyprland and
# re-broadcasts its keymap on every focus change, clobbering any
# `hyprctl switchxkblayout`. Letting fcitx5 own the layout state avoids
# that fight, and fcitx5 stays responsible for ~/.XCompose (compose key
# emoji shortcuts and the user/email bindings).
#
# Files (stowed here):
#   fcitx5/.config/fcitx5/profile          (group: gb-intl, us, fr)
#   hypr/.config/hypr/input.lua            (kb_layout for Hyprland's side)
#   hypr/.local/bin/keyboard-layout-cycle.sh (CTRL+SPACE: next layout,
#                                           mirrored into fcitx5; bar widget
#                                           is Omarchy's built-in one)

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

. "$SCRIPT_DIR/dotfiles-stow.sh"

# fcitx5 rewrites DefaultIM= in the profile on every layout switch. A clean
# filter (see .gitattributes) normalizes that line so the churn never shows
# up in git; filter registration is per-clone, hence done here.
git -C "$DOTFILES_DIR" config filter.fcitx5-profile.clean \
  "sed 's/^DefaultIM=.*/DefaultIM=keyboard-gb/'"

stow_pkg fcitx5
stow_pkg hypr

# Restart fcitx5 so it re-reads the stowed profile.
command -v omarchy-restart-app >/dev/null 2>&1 \
  && omarchy-restart-app fcitx5 --disable notificationitem >/dev/null 2>&1 \
  || { pkill -x fcitx5 2>/dev/null || true; sleep 0.5; setsid -f fcitx5 --disable notificationitem >/dev/null 2>&1 < /dev/null; }

echo "Done: keyboard layouts via fcitx5 (GB / US / FR). CTRL+SPACE cycles; the bar's keyboard widget shows the active one."
