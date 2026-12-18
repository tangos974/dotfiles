#!/usr/bin/env bash
#
# Zoom and Google Meet launchers that open Brave, not Mullvad Browser (which
# breaks both). Omarchy migrations rewrite ~/.local/share/applications/Zoom.desktop
# to its own omarchy-webapp-handler-zoom (Mullvad, via omarchy-launch-webapp),
# so the post-update hook conferencing-webapps re-runs this after every
# `omarchy update`.
#
#   ~/.local/bin/{zoom,meet}-webapp.sh       -> bin/ (the Brave launchers)
#   ~/.local/share/applications/Zoom.desktop  also the zoommtg:// / zoomus:// handler
#   ~/.local/share/applications/Google Meet.desktop
#   ~/.local/share/icons/hicolor/256x256/apps/google-meet.png
#
# Links clicked elsewhere go through web-browser-router.sh, which already sends
# Meet and Zoom hosts to Brave. Idempotent, no sudo.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
SRC="$DOTFILES_DIR/webapps"
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps"

mkdir -p "$HOME/.local/bin" "$apps" "$icons"
for script in zoom-webapp.sh meet-webapp.sh; do
  ln -sfn "$SCRIPT_DIR/$script" "$HOME/.local/bin/$script"
done

changed=0
for entry in Zoom "Google Meet"; do
  wanted=$(sed "s|@HOME@|$HOME|g" "$SRC/$entry.desktop")
  if [[ ! -f "$apps/$entry.desktop" || $(<"$apps/$entry.desktop") != "$wanted" ]]; then
    printf '%s\n' "$wanted" >"$apps/$entry.desktop"
    echo "Launcher: $entry opens Brave"
    changed=1
  fi
done

if ! cmp -s "$SRC/google-meet.png" "$icons/google-meet.png"; then
  install -m644 "$SRC/google-meet.png" "$icons/google-meet.png"
  gtk-update-icon-cache -q -t -f "${icons%/256x256/apps}" 2>/dev/null || true
fi

for scheme in zoommtg zoomus; do
  [[ $(xdg-mime query default "x-scheme-handler/$scheme") == Zoom.desktop ]] ||
    xdg-mime default Zoom.desktop "x-scheme-handler/$scheme"
done

((changed)) && update-desktop-database "$apps" 2>/dev/null || true
echo "Zoom and Google Meet launchers: Brave"
