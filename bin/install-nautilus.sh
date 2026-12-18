#!/usr/bin/env bash
#
# Nautilus as the file manager, in place of Omarchy 4.6's Folio ("Files").
# Omarchy's migration 1794330979 swapped them once; this swaps back:
#
#   - Folio out (it and Nautilus both own org.freedesktop.FileManager1), and
#     Nautilus, its previewer (sushi) and its extension support back in
#   - folders open in Nautilus (xdg-mime)
#   - other apps' Open/Save dialogs back on the GTK portal instead of Folio's
#   - Super+Shift+F / Super+Alt+Shift+F: omarchy-bin shadows
#     omarchy-launch-files{,-cwd}, which Omarchy hard-codes to folio
#
# Folio is also in remove-chat-and-media-apps.sh, so the post-update hook takes
# it out again if an update brings it back. Idempotent.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"   # stow_pkg reads this
. "$SCRIPT_DIR/dotfiles-stow.sh"

if pacman -Q folio >/dev/null 2>&1; then
  echo "Removing Folio"
  sudo pacman -Rns --noconfirm folio
fi
sudo pacman -S --needed --noconfirm nautilus sushi nautilus-python

xdg-mime default org.gnome.Nautilus.desktop inode/directory

# Omarchy's migration wrote FileChooser=folio;gtk here.
portals="$HOME/.config/xdg-desktop-portal/hyprland-portals.conf"
if [[ -f $portals ]] && grep -q '^org.freedesktop.impl.portal.FileChooser=.*folio' "$portals"; then
  sed -i 's/^org\.freedesktop\.impl\.portal\.FileChooser=.*/org.freedesktop.impl.portal.FileChooser=gtk/' "$portals"
  systemctl --user restart xdg-desktop-portal.service 2>/dev/null || true
  echo "Open/Save dialogs: GTK portal"
fi

stow_pkg omarchy-bin
echo "Done: Nautilus is the file manager (Super+Shift+F)."
