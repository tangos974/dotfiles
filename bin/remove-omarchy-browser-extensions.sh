#!/usr/bin/env bash
#
# Take Omarchy's bundled browser extensions back out of every Chromium-based
# browser. Omarchy migrations add them to ~/.config/<browser>-flags.conf as
# --load-extension=/usr/share/omarchy/default/chromium/extensions/... (Copy URL,
# yt-dlp download, WhatsApp Slim, and whatever comes next) and register their
# native messaging hosts (com.omarchy.*.json) in the config folder of every
# browser Omarchy knows, installed or not.
#
# Removes only Omarchy's entries: other --load-extension paths and flags stay.
# A NativeMessagingHosts folder, and the browser folder above it, is removed
# only when that leaves it empty (i.e. Omarchy created it just for this).
# Idempotent; the remove-undesired-apps post-update hook runs it after every
# `omarchy update`.

set -euo pipefail

omarchy_ext=/usr/share/omarchy/default/chromium/extensions/

for conf in "$HOME"/.config/*-flags.conf; do
  [[ -f $conf ]] || continue
  conf=$(readlink -f "$conf")
  grep -qF -- "$omarchy_ext" "$conf" || continue
  python3 -I - "$conf" "$omarchy_ext" <<'PY'
import sys
path, prefix = sys.argv[1], sys.argv[2]
out = []
for line in open(path).read().splitlines():
    if line.startswith("--load-extension="):
        kept = [p for p in line.split("=", 1)[1].split(",") if p and not p.startswith(prefix)]
        if not kept:
            continue
        line = "--load-extension=" + ",".join(kept)
    out.append(line)
open(path, "w").write("\n".join(out) + "\n")
PY
  echo "Removed Omarchy's extensions from ${conf/#$HOME/\~}"
done

shopt -s nullglob
for host in "$HOME"/.config/*/NativeMessagingHosts/com.omarchy.*.json \
  "$HOME"/.config/*/*/NativeMessagingHosts/com.omarchy.*.json; do
  rm -f -- "$host"
  echo "Removed ${host/#$HOME/\~}"
  dir=${host%/*}
  rmdir -- "$dir" 2>/dev/null && rmdir -- "${dir%/*}" 2>/dev/null || true
done
