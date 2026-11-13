#!/bin/sh
# Install GNOME Calculator. Omarchy 4 replaced it with Omacalc, which has no
# scientific / programming / conversion modes. The calculator keys
# (SUPER+SHIFT+Q, XF86Calculator) are pointed at it in hypr/bindings.lua and
# its window floats via hypr/windowrules.lua.

if command -v gnome-calculator >/dev/null 2>&1; then
  echo "gnome-calculator already installed — skipping."
  exit 0
fi

sudo pacman -S --needed --noconfirm gnome-calculator
