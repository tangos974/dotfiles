#!/bin/sh
# Install the Omarchy shell plugins kept in omarchy-plugins/ as real copies.
# They are NOT stowed: the shell refuses symlinks anywhere inside a plugin
# folder (`omarchy plugin validate`). Re-run after editing a plugin.
#
# Plugins:
#   tang.keyboard-layout  clone of omarchy.keyboard-layout whose label is the
#                         xkb layout code (GB / US / FR) instead of the
#                         language brief, which reads EN for both gb and us.

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
SRC="$(cd -- "${SCRIPT_DIR}/../omarchy-plugins" && pwd)"
DEST="$HOME/.config/omarchy/plugins"
mkdir -p "$DEST"

for dir in "$SRC"/*/; do
  id="$(basename "$dir")"
  rm -rf "${DEST:?}/$id"
  cp -r "$dir" "$DEST/$id"
  if command -v omarchy >/dev/null 2>&1; then
    omarchy plugin validate "$DEST/$id"
  fi
done

if command -v omarchy >/dev/null 2>&1; then
  # The clone replaces the built-in widget in the bar; idempotent.
  if ! omarchy plugin list 2>/dev/null | grep -q "^tang.keyboard-layout .*enabled"; then
    omarchy plugin disable omarchy.keyboard-layout >/dev/null 2>&1 || true
    omarchy plugin enable tang.keyboard-layout --section center >/dev/null 2>&1 || true
  fi
  command -v omarchy-restart-shell >/dev/null 2>&1 && omarchy-restart-shell >/dev/null 2>&1 || true
fi

echo "Done: Omarchy shell plugins installed from $SRC."
