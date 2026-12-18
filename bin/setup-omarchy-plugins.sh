#!/bin/sh
# Omarchy shell (Quickshell) plugins and bar layout.
#
# The plugins live in omarchy/.config/omarchy/plugins/ and arrive through the
# normal `stow_pkg omarchy`: the shell forbids symlinks INSIDE a plugin folder,
# but stow folds the whole plugins/ directory into one symlink, so each plugin
# folder is a real directory and validates fine.
#
# This script then (idempotently):
#   1. validates every plugin,
#   2. swaps the cloned built-ins for their clones (manifest "clonedFrom"),
#   3. seeds the bar entries from bin/omarchy-bar-entries.json (Omarchy's
#      built-in `type: command` modules = the old Waybar custom modules, plus
#      the active-window widget),
#   4. restarts the shell.

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
. "$SCRIPT_DIR/dotfiles-stow.sh"
stow_pkg omarchy
stow_pkg hypr
stow_pkg speech-dispatcher

PLUGINS="$HOME/.config/omarchy/plugins"
SHELL_JSON="$HOME/.config/omarchy/shell.json"
ENTRIES="$SCRIPT_DIR/omarchy-bar-entries.json"

command -v omarchy >/dev/null 2>&1 || { echo "omarchy CLI not found; is this Omarchy 4?" >&2; exit 1; }

for dir in "$PLUGINS"/*/; do
  [ -f "$dir/manifest.json" ] || continue
  omarchy plugin validate "$dir"
done

# plugin id : bar section the original lives in
SECTIONS="
tang.keyboard-layout center
tang.workspaces left
tang.bluetooth right
tang.monitor right
tang.network right
tang.indicators center
tang.power right
"
list="$(omarchy plugin list 2>/dev/null || true)"
echo "$SECTIONS" | while read -r id section; do
  [ -n "$id" ] || continue
  source_id="$(sed -n 's/.*"clonedFrom": *"\([^"]*\)".*/\1/p' "$PLUGINS/$id/manifest.json")"
  if ! printf '%s\n' "$list" | grep -q "^$id .*enabled"; then
    [ -n "$source_id" ] && omarchy plugin disable "$source_id" >/dev/null 2>&1 || true
    omarchy plugin enable "$id" --section "$section" >/dev/null 2>&1 || true
  fi
done

# Seed bar entries that aren't there yet (matched on id + name).
python3 - "$SHELL_JSON" "$ENTRIES" <<'PY'
import json, sys
shell_path, entries_path = sys.argv[1], sys.argv[2]
shell = json.load(open(shell_path))
spec = json.load(open(entries_path))
layout = shell.setdefault("bar", {}).setdefault("layout", {})
changed = False
def key(e): return (e.get("id"), e.get("name"))
# Retired entries: the "display" and "cast" buttons (folded into the
# tang.monitor panel as "Arrange displays" / "Cast screen"), the "vortix"
# button (folded into tang.network) and the built-in "tts" command module
# and the mic/read-aloud widgets (both are indicators inside tang.indicators).
retired = {"display", "cast", "vortix", "tts", "tang.command", "omarchy.microphone"}
for rows in layout.values():
    if any(e.get("id") in retired for e in rows):
        rows[:] = [e for e in rows if e.get("id") not in retired]
        changed = True
present = {key(e) for rows in layout.values() for e in rows}
for block in spec["blocks"]:
    section = block["section"]
    rows = layout.setdefault(section, [])
    new = [e for e in block["entries"] if key(e) not in present]
    if not new: continue
    present |= {key(e) for e in new}
    if "after" in block:
        idx = next((i + 1 for i, e in enumerate(rows) if e.get("id") == block["after"]), len(rows))
    else:
        idx = int(block.get("index", len(rows)))
    rows[idx:idx] = new
    changed = True
    print(f"bar: added {[e.get('name') or e['id'] for e in new]} to {section}")
if changed:
    json.dump(shell, open(shell_path, "w"), indent=2); open(shell_path, "a").write("\n")
else:
    print("bar: entries already present")
PY

# Omarchy 4.6 shows its app dock on every workspace, popping up at the screen
# edge (migration 1796068911 set it to "hidden"). Not wanted here.
omarchy dock visibility off >/dev/null

command -v omarchy-restart-shell >/dev/null 2>&1 && omarchy-restart-shell >/dev/null 2>&1 || true
echo "Done: Omarchy shell plugins validated, clones enabled, bar entries seeded, dock off."
