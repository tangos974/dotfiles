#!/usr/bin/env bash

set -euo pipefail

packages=(
  signal-desktop
  spotify
  1password
  1password-beta
  cliamp
  gliff
  hype
  omawrite
  omacut
  signed
  xournalpp
  aether
  herdr
  typora
  foot
  # Omarchy 4.6: local AI models and the apps built on them
  fantasi
  flowtunes
  omarchy-local-ai
  podman
  crun
  # Omarchy 4.6 file manager; Nautilus instead (install-nautilus.sh)
  folio
  # Omarchy's basic calculator; GNOME Calculator instead (install-gnome-calculator.sh)
  omacalc
)

to_remove=()
for pkg in "${packages[@]}"; do
  if pacman -Q "$pkg" >/dev/null 2>&1; then
    to_remove+=("$pkg")
  fi
done

if ((${#to_remove[@]} == 0)); then
  echo "No matching packages are installed."
  exit 0
fi

echo "Removing: ${to_remove[*]}"
sudo pacman -Rns --noconfirm "${to_remove[@]}"

