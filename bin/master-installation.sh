#!/bin/sh
#
# Full dotfiles bootstrap for Omarchy + Arch. Clone this repo to ~/dotfiles, then run:
#   ./bin/master-installation.sh
#
# Idempotent: every step short-circuits if already done. Re-run after pulling
# upstream to re-stow configs and apply any new packages.
#
# Phases:
#   0) Prerequisites — install GNU Stow
#   1) Packages + base config stows
#   2) Per-feature setup (keyboard layouts, ghostty preload, lid/sleep, preload daemon)
#   3) Webapps + Mullvad profiles (policies + per-profile configs)
#   4) Optional cleanup (uninstall undesired packages)
#
# Each install-*.sh installs a single tool. Each setup-*.sh / stow-*.sh
# configures something already installed (no package install). See README.md.

# set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
DOTFILES_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

[ -d "$DOTFILES_DIR" ] || die "Expected dotfiles at ${DOTFILES_DIR} (parent of bin/)."

# shellcheck source=dotfiles-stow.sh
. "$SCRIPT_DIR/dotfiles-stow.sh"

# ---------------------------------------------------------------------------
# 0) Prerequisites
# ---------------------------------------------------------------------------

echo "==> [0/4] Prerequisites"
echo "  -> GNU Stow"
"$SCRIPT_DIR/install-stow.sh"

echo "  -> mise + pinned runtimes (node@lts, go, python, uv)"
"$SCRIPT_DIR/install-mise.sh"

# ---------------------------------------------------------------------------
# 1) Packages + base config stows
#    Each script installs its tool (skipping if already present) and stows the
#    matching dotfiles package(s).
# ---------------------------------------------------------------------------

echo "==> [1/4] Packages and base config stows"
echo "  -> Bash dotfiles (~/.bashrc)"
"$SCRIPT_DIR/stow-bash.sh"

echo "  -> Mullvad Browser (default browser; stows hypr / uwsm / omarchy-bin)"
"$SCRIPT_DIR/install-mullvad-browser.sh"

echo "  -> Hyprland extras (split-monitor-workspaces Lua plugin, hypridle)"
"$SCRIPT_DIR/install-hypr-extras.sh"

echo "  -> Terminals (Kitty, Ghostty)"
"$SCRIPT_DIR/install-kitty.sh"
"$SCRIPT_DIR/install-ghostty.sh"
"$SCRIPT_DIR/setup-ssh-term.sh"
command -v omarchy-default-terminal >/dev/null 2>&1 && omarchy-default-terminal ghostty >/dev/null 2>&1 || true

echo "  -> File manager (Nautilus instead of Omarchy's Folio)"
"$SCRIPT_DIR/install-nautilus.sh"

echo "  -> CLI tools + small apps (tree, gnome-calculator, satty, kubectl/kubectx/k9s, jolt, vortix, vncviewer)"
"$SCRIPT_DIR/install-tree.sh"
"$SCRIPT_DIR/install-gnome-calculator.sh"
"$SCRIPT_DIR/install-satty.sh"
"$SCRIPT_DIR/install-kubernetes-tools.sh"
"$SCRIPT_DIR/install-jolt.sh"
"$SCRIPT_DIR/install-vortix.sh"
"$SCRIPT_DIR/install-tigervnc-viewer.sh"

# ---------------------------------------------------------------------------
# 2) Per-feature setup (depends on configs already stowed by phase 1)
# ---------------------------------------------------------------------------

echo "==> [2/4] Per-feature setup"

echo "  -> Text-to-speech (speech-dispatcher -> FastKoko)"
"$SCRIPT_DIR/install-speech-dispatcher.sh"

echo "  -> Keyboard layouts (UK / US / FR via fcitx5)"
"$SCRIPT_DIR/setup-keyboard-layouts.sh"

echo "  -> Omarchy shell plugins (bar keyboard-layout widget showing GB/US/FR)"
"$SCRIPT_DIR/setup-omarchy-plugins.sh"

echo "  -> Omarchy bar lock (widgets can't be dragged off the bar by accident)"
"$SCRIPT_DIR/setup-omarchy-bar-lock.sh"

echo "  -> Great Wave branding (login, boot/shutdown, banner, bar and menu icons)"
"$SCRIPT_DIR/setup-great-wave-branding.sh" ||
  printf '%s\n' "  Note: rerun setup-great-wave-branding.sh to publish the login/boot art." >&2

echo "  -> User systemd drop-ins (UI CPU priority)"
# Unfolded: systemd ignores drop-ins behind a symlinked *.d directory.
stow -t "$HOME" --no-folding systemd-user
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload
  # systemctl --user try-restart app-com.mitchellh.ghostty.service 2>/dev/null || true
  # We don't want to restart the terminal if itś the one running the script
fi

echo "  -> OpenCode config (config only; binary installed separately)"
"$SCRIPT_DIR/setup-opencode.sh"

echo "  -> Claude Code homelab access (instructions + MCP servers; binary installed separately)"
"$SCRIPT_DIR/setup-claude-code.sh"

echo "  -> systemd-logind lid + sleep drop-ins (suspend-then-hibernate)"
"$SCRIPT_DIR/setup-systemd-lid-sleep.sh"

echo "  -> Battery charge window 50-90% on AC (Dell charge control; skipped if absent)"
[ -f /sys/class/power_supply/BAT0/charge_types ] || [ -f /sys/class/power_supply/BAT0/charge_type ] && "$SCRIPT_DIR/setup-battery-charge-limit.sh" || true

echo "  -> Preload daemon (system-wide AUR readahead service)"
"$SCRIPT_DIR/install-preload-daemon.sh"

echo "  -> sched_ext interactive scheduler (scx_bpfland, anti-stutter)"
"$SCRIPT_DIR/install-scx-scheduler.sh"

echo "  -> CPU reservation (cpuset: dedicate 1 thread to the compositor)"
"$SCRIPT_DIR/setup-cpu-reservation.sh"

echo "  -> Extra DNS provider: DigiGes (root helper + sudoers rule; does not switch DNS)"
"$SCRIPT_DIR/setup-dns-providers.sh"

echo "  -> Homelab NAS automount + .home DNS delegate (works with or without the tunnel)"
"$SCRIPT_DIR/setup-homelab-nas.sh"

echo "  -> Homelab WireGuard profile from Infisical (needs ~/Homelab + infisical login; does not connect)"
"$SCRIPT_DIR/setup-homelab-tunnel.sh" ||
  printf '%s\n' "  Note: rerun setup-homelab-tunnel.sh once ~/Homelab is cloned and infisical is logged in." >&2

# ---------------------------------------------------------------------------
# 3) Webapps + Mullvad profiles
#    Policies require sudo. Missing profiles are created automatically.
# ---------------------------------------------------------------------------

echo "==> [3/4] Webapps + Mullvad profiles"
echo "  -> Webapps (Deezer, Yahoo Mail)"
"$SCRIPT_DIR/install-deezer-webapp.sh"
"$SCRIPT_DIR/install-yahoo-mail-webapp.sh"

echo "  -> Mullvad Browser policies (unified extensions)"
"$SCRIPT_DIR/setup-mullvad-policies.sh" ||
  printf '%s\n' "  Note: rerun setup-mullvad-policies.sh to install extension policies." >&2

echo "  -> Mullvad profile configs (Perso, Easier, WebApps)"
"$SCRIPT_DIR/setup-mullvad-profiles.sh" || true

# ---------------------------------------------------------------------------
# 4) Optional cleanup
# ---------------------------------------------------------------------------

echo "==> [4/4] Optional cleanup"
echo "  -> Remove undesired chat/media packages (signal, spotify, 1password, cliamp, gliff, hype, omawrite, omacut, signed, xournalpp, aether, herdr, typora, foot)"
"$SCRIPT_DIR/remove-chat-and-media-apps.sh"
echo "  -> Remove undesired web app launchers (Basecamp, Google Contacts, Messages, Photos, HEY, foot, typora, Alacritty)"
"$SCRIPT_DIR/remove-undesired-webapps.sh"

echo
echo "Master installation finished."
echo
echo "Optional manual step (edits /boot/limine.conf — run when ready):"
echo "  ${SCRIPT_DIR}/setup-limine-quiet-boot.sh"
