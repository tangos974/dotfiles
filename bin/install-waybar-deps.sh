#!/bin/sh
# Install + verify every external command the Waybar bar depends on
# (waybar/.config/waybar/config.jsonc and waybar/.config/waybar/scripts/*).
#
# Most of these ship with omarchy-base; they are listed anyway so the bar is
# self-describing and `--needed` makes the install a no-op when present.
# Idempotent. Safe to rerun. `--check` only verifies (no install, no sudo).
set -eu

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

need_cmd() { command -v "$1" >/dev/null 2>&1; }

pkg_install() {
  if need_cmd yay; then
    yay -S --needed --noconfirm "$@"
  else
    sudo pacman -S --needed --noconfirm "$@"
  fi
}

# module                    -> packages
# workspaces/menu/update    -> hyprland (hyprctl), xdg-terminal-exec, uwsm (uwsm-app)
# cpu/memory                -> btop, ghostty (install-ghostty.sh), procps-ng
# custom/disk               -> dust
# custom/battery            -> power-profiles-daemon, jq, gawk, jolt (install-jolt.sh)
# custom/vortix             -> vortix + wireguard-tools (install-vortix.sh)
# custom/always-on          -> libnotify (notify-send), systemd-user stow
# custom/display            -> nwg-displays
# custom/cast               -> gnome-network-displays (AUR)
# custom/keyboard-layout    -> fcitx5, gum, python-dbus (setup-keyboard-layouts.sh)
# custom/mic                -> libpulse (pactl), swayosd
# custom/tts                -> speech-dispatcher (install-speech-dispatcher.sh)
# pulseaudio                -> pamixer
# screen-share picker fix   -> hyprland-preview-share-picker, util-linux (flock)
REPO_PKGS="hyprland xdg-terminal-exec uwsm btop procps-ng dust \
power-profiles-daemon jq gawk libnotify nwg-displays fcitx5 gum \
libpulse swayosd pamixer hyprland-preview-share-picker util-linux wl-clipboard"
AUR_PKGS="gnome-network-displays"

if [ "$CHECK_ONLY" -eq 0 ]; then
  pkg_install $REPO_PKGS
  if need_cmd yay; then
    yay -S --needed --noconfirm $AUR_PKGS
  else
    printf 'WARN: yay not found; install from AUR manually: %s\n' "$AUR_PKGS" >&2
  fi
fi

# Verify every binary the bar calls. Tools owned by other install scripts
# are checked too so a partial master run is visible here.
missing=""
for c in hyprctl xdg-terminal-exec uwsm-app btop ghostty free dust \
  powerprofilesctl jq awk jolt notify-send nwg-displays gnome-network-displays \
  fcitx5-remote gum python3 pactl swayosd-client pamixer vortix wg \
  spd-say hyprland-preview-share-picker flock wl-copy; do
  need_cmd "$c" || missing="$missing $c"
done

if [ -n "$missing" ]; then
  printf 'Waybar deps MISSING:%s\n' "$missing" >&2
  printf 'Owned by other scripts: ghostty->install-ghostty.sh, jolt->install-jolt.sh, vortix/wg->install-vortix.sh, spd-say->install-speech-dispatcher.sh\n' >&2
  exit 1
fi
echo "Waybar deps: all present."
