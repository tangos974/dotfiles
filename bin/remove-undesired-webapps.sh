#!/usr/bin/env bash

# Remove the launchers Omarchy copies into ~/.local/share/applications (web
# apps, plus foot) that are not wanted on this box.
# Safe to rerun: launchers that are already gone are skipped.

set -euo pipefail

web_apps=(
  Basecamp
  "Google Contacts"
  "Google Messages"
  "Google Photos"
  HEY
  # Not a web app: Omarchy copies its own foot launcher here, and it outlives
  # the foot package (removed by remove-chat-and-media-apps.sh).
  foot
  typora
  Alacritty
  # Omarchy 4.6's launcher for its bundled browser games
  "Game Vibes"
)

apps_dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
icons_dir="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor"

removed=0
for app in "${web_apps[@]}"; do
  [[ -e "$apps_dir/$app.desktop" ]] || continue

  echo "Removing web app: $app"
  OMARCHY_REMOVE_NOTIFY=false omarchy-webapp-remove "$app"

  # omarchy-webapp-remove only clears the 256x256 icon; drop other sizes too.
  find "$icons_dir" -path '*/apps/*' -iname "$app.png" -delete 2>/dev/null || true
  removed=$((removed + 1))
done

if ((removed == 0)); then
  echo "No matching web apps are installed."
fi
