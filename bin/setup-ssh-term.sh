#!/usr/bin/env bash
# Make every SSH connection report TERM=xterm-256color instead of Ghostty's
# xterm-ghostty (see ssh/.ssh/config.d/terminal.conf for why).
#
# ~/.ssh/config itself stays untracked (it holds private hosts): this stows
# the shared snippet into ~/.ssh/config.d/ and appends one Include to the end
# of ~/.ssh/config. Safe to rerun.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"   # stow_pkg reads this
SSH_CONFIG="${HOME}/.ssh/config"
MARKER='Include ~/.ssh/config.d/*.conf'

# shellcheck source=dotfiles-stow.sh
. "${SCRIPT_DIR}/dotfiles-stow.sh"

install -d -m 700 "${HOME}/.ssh" "${HOME}/.ssh/config.d"
stow_pkg ssh

if [ ! -e "$SSH_CONFIG" ]; then
  install -m 600 /dev/null "$SSH_CONFIG"
fi

if grep -qF "$MARKER" "$SSH_CONFIG"; then
  echo "~/.ssh/config already includes config.d — skipping."
else
  # Last in the file: ssh keeps the first value it finds for each option, so
  # anything set for a specific host above still takes precedence.
  cat >>"$SSH_CONFIG" <<CONF

# Added by dotfiles (bin/setup-ssh-term.sh): shared defaults, kept last so
# host-specific settings above win.
Host *
    $MARKER
CONF
  echo "Appended the config.d include to ~/.ssh/config."
fi

ssh -G terminal-check.invalid 2>/dev/null | grep -i '^setenv' || {
  echo "Warning: ssh does not report the TERM override; check ~/.ssh/config." >&2
  exit 1
}
