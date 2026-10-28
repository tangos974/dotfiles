#!/usr/bin/env bash
# Push-to-talk dictation that works with microphones muted by default.
#   dictate-ptt.sh start   unmute every mic if needed, then start voxtype recording
#   dictate-ptt.sh stop    stop recording, then re-mute if the mics were muted before
#   dictate-ptt.sh toggle  same pair, driven by voxtype's recording state
# Bound to F9 (hold) and SUPER+CTRL+X (toggle) in ~/.config/hypr/bindings.lua.
set -u
STATE="${XDG_RUNTIME_DIR:-/tmp}/dictate-ptt.was-muted"

mics_muted() { mic-all.py status 2>/dev/null | grep -q '"muted": true'; }
recording() { omarchy-voxtype-status 2>/dev/null | grep -q '"recording"'; }

begin() {
  if mics_muted; then touch "$STATE"; mic-all.py unmute; else rm -f "$STATE"; fi
  voxtype record start
}

finish() {
  voxtype record stop
  if [[ -e $STATE ]]; then rm -f "$STATE"; mic-all.py mute; fi
}

case "${1:-}" in
  start) begin ;;
  stop) finish ;;
  toggle) if recording; then finish; else begin; fi ;;
  *) echo "usage: dictate-ptt.sh start|stop|toggle" >&2; exit 2 ;;
esac
