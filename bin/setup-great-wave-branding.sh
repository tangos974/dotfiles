#!/bin/sh
# Replace every Omarchy logo / icon with Hokusai's Great Wave as ASCII art, in a
# way Omarchy updates don't undo. Nothing under /usr/share/omarchy is edited:
#
#   login screen (greetd) + boot splash / disk unlock prompt (omarchy-splash)
#       branding/unlock.png drawn by our own Logo.qml, installed by
#       bin/setup-great-wave-login.sh, re-checked after each update by
#       hooks/post-update.d/great-wave-unlock
#   terminal banner (updates, installs)   omarchy-bin override of omarchy-show-logo
#   bar menu button                       tang.menu-button plugin
#   menu rows with the logo glyph         extensions/omarchy-menu.jsonc
#   "omarchy" app icon                    ~/.local/share/icons (shadows /usr/share)
#   About + screensaver                   branding/about.txt, screensaver.txt
#
# Idempotent. Asks for sudo once (system files + boot image rebuild) when the
# login/boot art is not the wave yet.

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"   # stow_pkg reads this
. "$SCRIPT_DIR/dotfiles-stow.sh"
stow_pkg omarchy
stow_pkg omarchy-bin

SHELL_JSON="$HOME/.config/omarchy/shell.json"

omarchy plugin validate "$HOME/.config/omarchy/plugins/tang.menu-button"

# Swap the bar's menu button in place. The omarchy.menu plugin stays enabled:
# it is still the menu, only its bar button goes.
python3 - "$SHELL_JSON" <<'PY'
import json, sys
path = sys.argv[1]
shell = json.load(open(path))
changed = False
for rows in shell.get("bar", {}).get("layout", {}).values():
    for entry in rows:
        if entry.get("id") == "omarchy.menu":
            entry["id"] = "tang.menu-button"
            changed = True
if changed:
    json.dump(shell, open(path, "w"), indent=2); open(path, "a").write("\n")
    print("bar: menu button swapped for tang.menu-button")
else:
    print("bar: menu button already swapped (or not on the bar)")
PY

gtk-update-icon-cache -q -t -f "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

"$SCRIPT_DIR/setup-great-wave-login.sh"
echo "Done: Great Wave branding in place."
