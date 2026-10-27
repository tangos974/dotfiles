#!/usr/bin/env bash
# Cycle to the next xkb layout. Hyprland xkb is authoritative; the fcitx5
# input-method label is mirrored so the bar's keyboard widget agrees.
# Bound to CTRL+SPACE in ~/.config/hypr/bindings.lua (intercepts fcitx5's
# own trigger so both paths stay in sync).

set -euo pipefail

read -r LAYOUT_CSV ACTIVE_IDX < <(
  hyprctl devices -j | python3 -c '
import json, sys
d = json.load(sys.stdin)
kbs = [k for k in d.get("keyboards", []) if "virtual" not in k.get("name", "").lower()]
kb = kbs[0] if kbs else {"layout": "", "active_layout_index": 0}
print(kb.get("layout", ""), kb.get("active_layout_index", 0))
'
)

IFS=',' read -r -a LAYOUTS <<<"$LAYOUT_CSV"
count="${#LAYOUTS[@]}"
[[ "$count" -lt 2 ]] && exit 0

next_idx=$(( (ACTIVE_IDX + 1) % count ))
next_code="${LAYOUTS[$next_idx]// /}"

hyprctl switchxkblayout all "$next_idx" >/dev/null

fcitx_im_for() {
  case "$1" in
    gb) echo "keyboard-gb-intl" ;;
    us) echo "keyboard-us" ;;
    fr) echo "keyboard-fr" ;;
    *)  echo "keyboard-$1" ;;
  esac
}

if command -v fcitx5-remote >/dev/null 2>&1; then
  fcitx5-remote -s "$(fcitx_im_for "$next_code")" >/dev/null 2>&1 || true
fi

# Nudge the Quickshell bar's keyboard-layout widget.
omarchy-shell -q omarchy.keyboard-layout refresh >/dev/null 2>&1 || true
