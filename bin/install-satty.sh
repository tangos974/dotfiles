#!/bin/sh
# Install the pre-Omasnap screenshot tools: Satty (annotation editor) and
# wayfreeze (freezes the screen while selecting). Omarchy dropped both for
# Omasnap; the omarchy-capture-screenshot override in omarchy-bin/ uses them
# again. Also run by the remove-undesired-apps post-update hook, so an Omarchy
# update that drops them puts them back.

missing=""
for pkg in satty wayfreeze; do
  pacman -Q "$pkg" >/dev/null 2>&1 || missing="$missing $pkg"
done

if [ -z "$missing" ]; then
  echo "satty and wayfreeze already installed — skipping."
  exit 0
fi

# shellcheck disable=SC2086
sudo pacman -S --needed --noconfirm $missing
