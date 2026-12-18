#!/bin/bash
# Great Wave on Omarchy 4.6+'s boot splash / disk unlock prompt (omarchy-splash,
# drawn by Quickshell in the initramfs) and on its login screen (greetd running
# the same QML). Both draw the Omarchy wordmark from a package-owned Logo.qml,
# so nothing under /usr/share/omarchy is edited. Instead:
#
#   /usr/local/share/great-wave-splash/   Logo.qml + unlock.png (the art)
#   /etc/initcpio/install/great-wave-splash
#   /etc/mkinitcpio.conf.d/zz-great-wave-splash.conf
#                                         put both into the boot image right
#                                         after Omarchy's omarchy-splash hook
#   /usr/local/bin/great-wave-greeter     login screen wrapper, named in
#                                         /etc/greetd/config.toml
#   great-wave-shutdown.{path,service}    put the wave over Omarchy's shutdown
#                                         icon (/var/lib/omarchy/login/
#                                         shutdown.png) whenever a theme change
#                                         redraws it
#
# Also merges omarchy_hooks.conf.pacnew once: an old, locally edited
# omarchy_hooks.conf kept the Plymouth HOOKS line and blocked the move to
# omarchy-splash.
#
# Run as your user: it checks first and asks for sudo only when something is
# missing or stale. Rebuilds the boot images only when their contents change.
# The hook post-update.d/great-wave-unlock runs it after every omarchy update.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
SRC="$DOTFILES_DIR/login-splash"
ART="$DOTFILES_DIR/omarchy/.config/omarchy/branding/unlock.png"

SHARE=/usr/local/share/great-wave-splash
GREETD=/etc/greetd/config.toml
HOOKS_CONF=/etc/mkinitcpio.conf.d/omarchy_hooks.conf
STOCK_GREETER=/usr/share/omarchy/default/splash/greeter
OUR_GREETER=/usr/local/bin/great-wave-greeter

# source -> destination: the art, the boot image hook, the greeter wrapper and
# the shutdown icon units.
FILES=(
  "$SRC/Logo.qml:$SHARE/Logo.qml"
  "$ART:$SHARE/unlock.png"
  "$SRC/great-wave-splash.initcpio:/etc/initcpio/install/great-wave-splash"
  "$SRC/zz-great-wave-splash.conf:/etc/mkinitcpio.conf.d/zz-great-wave-splash.conf"
  "$SRC/great-wave-greeter:$OUR_GREETER"
  "$SRC/great-wave-shutdown.path:/etc/systemd/system/great-wave-shutdown.path"
  "$SRC/great-wave-shutdown.service:/etc/systemd/system/great-wave-shutdown.service"
)
SHUTDOWN_ICON=/var/lib/omarchy/login/shutdown.png

in_place() {
  local pair
  [[ ! -e $HOOKS_CONF.pacnew ]] || return 1
  for pair in "${FILES[@]}"; do
    cmp -s "${pair%%:*}" "${pair#*:}" || return 1
  done
  grep -qF "command = \"$STOCK_GREETER " "$GREETD" && return 1
  systemctl -q is-enabled great-wave-shutdown.path 2>/dev/null || return 1
  [[ ! -d ${SHUTDOWN_ICON%/*} ]] || cmp -s "$ART" "$SHUTDOWN_ICON"
}

if in_place; then
  echo "Great Wave login and boot splash: already in place"
  exit 0
fi

if (( EUID != 0 )); then
  echo "Great Wave login and boot splash: installing (needs sudo)"
  exec sudo "$0" "$@"
fi

rebuild=0

if [[ -e $HOOKS_CONF.pacnew ]]; then
  cp -a "$HOOKS_CONF" "$HOOKS_CONF.pre-omarchy-splash"
  mv "$HOOKS_CONF.pacnew" "$HOOKS_CONF"
  echo "Merged $HOOKS_CONF.pacnew (old file kept as $HOOKS_CONF.pre-omarchy-splash)"
  rebuild=1
fi

for pair in "${FILES[@]}"; do
  src=${pair%%:*} dest=${pair#*:}
  cmp -s "$src" "$dest" && continue
  case $dest in
    "$OUR_GREETER" | /etc/initcpio/install/*) mode=755 ;;
    *) mode=644 ;;
  esac
  install -Dm"$mode" "$src" "$dest"
  echo "Installed $dest"
  case $dest in
    "$OUR_GREETER" | /etc/systemd/system/*) ;;
    *) rebuild=1 ;;
  esac
done

systemctl daemon-reload
systemctl enable --now great-wave-shutdown.path
systemctl start great-wave-shutdown.service
echo "Shutdown screen: Great Wave in $SHUTDOWN_ICON"

# omarchy-system-login rewrites this file whole; put our greeter back in it.
# greetd reads it when it starts, so this takes effect at the next boot.
if grep -qF "command = \"$STOCK_GREETER " "$GREETD"; then
  sed -i "s|command = \"$STOCK_GREETER |command = \"$OUR_GREETER |" "$GREETD"
  echo "Login screen: $GREETD now runs $OUR_GREETER (from the next boot)"
fi

if (( rebuild )); then
  echo "Rebuilding the boot images"
  omarchy-update-boot-splash
fi
echo "Done: Great Wave on the login screen and boot splash."
