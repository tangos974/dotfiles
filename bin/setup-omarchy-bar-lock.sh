#!/bin/bash
# Stops bar widgets from being dragged off (and so deleted from shell.json) by
# accident. Installs bin/omarchy-bar-lock root-owned to /usr/local/bin, a pacman
# hook that re-applies it after every omarchy upgrade, applies it now and
# restarts the shell. See bin/omarchy-bar-lock for the why.
#
#   setup-omarchy-bar-lock.sh              install and lock
#   setup-omarchy-bar-lock.sh --uninstall  unlock, remove helper and hook

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HELPER=/usr/local/bin/omarchy-bar-lock
HOOK=/etc/pacman.d/hooks/omarchy-bar-lock.hook

restart_shell() {
  command -v omarchy-restart-shell >/dev/null 2>&1 && omarchy-restart-shell >/dev/null 2>&1 || true
}

if [ "${1:-}" = "--uninstall" ]; then
  [ -x "$HELPER" ] && sudo "$HELPER" --revert
  sudo rm -f "$HELPER" "$HOOK"
  restart_shell
  echo "Bar lock removed."
  exit 0
fi

sudo install -o root -g root -m 0755 "$SCRIPT_DIR/omarchy-bar-lock" "$HELPER"

sudo install -d -m 0755 "$(dirname "$HOOK")"
sudo tee "$HOOK" >/dev/null <<EOF
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = omarchy

[Action]
Description = Locking the Omarchy bar against widget drags...
When = PostTransaction
Exec = $HELPER
EOF

sudo "$HELPER"
restart_shell
