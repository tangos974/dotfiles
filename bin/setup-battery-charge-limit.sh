#!/usr/bin/env bash
# Keep the battery between START and END percent while on AC (Dell Latitude).
#
# The dell_laptop kernel driver exposes Dell's charge settings under
# /sys/class/power_supply/BAT0: `charge_types` (Trickle/Fast/Standard/Adaptive/
# Custom; the active one in brackets, older kernels name it `charge_type`) and
# charge_control_{start,end}_threshold. The thresholds only take
# effect in the Custom mode; Omarchy shows them either way, so a "50-90%" label
# with a battery sitting at 100% means the mode is still Fast.
#
# Persists through a udev rule so the setting survives reboots (the values
# live in the battery firmware, but the kernel resets charge_type on boot).
# Requires sudo.
set -euo pipefail

START="${1:-50}"
END="${2:-90}"
BAT=/sys/class/power_supply/BAT0
RULE=/etc/udev/rules.d/90-battery-charge-limit.rules

if [[ -f $BAT/charge_types ]]; then TYPE_ATTR=charge_types
elif [[ -f $BAT/charge_type ]]; then TYPE_ATTR=charge_type
else echo "No Dell charge control on this machine ($BAT/charge_types missing)." >&2; exit 1; fi
(( START >= 50 && START < END && END <= 100 )) || { echo "Thresholds must satisfy 50 <= START < END <= 100." >&2; exit 1; }

apply() {
  # Order matters: end before start when raising, start before end when lowering.
  echo "$END" | sudo tee "$BAT/charge_control_end_threshold" >/dev/null
  echo "$START" | sudo tee "$BAT/charge_control_start_threshold" >/dev/null
  echo Custom | sudo tee "$BAT/$TYPE_ATTR" >/dev/null
}

apply

sudo tee "$RULE" >/dev/null <<EOF
# Installed by dotfiles/bin/setup-battery-charge-limit.sh: Dell custom charge
# window ${START}-${END}% so a docked laptop doesn't sit at 100%.
ACTION=="add", SUBSYSTEM=="power_supply", KERNEL=="BAT0", ATTR{charge_control_end_threshold}="${END}", ATTR{charge_control_start_threshold}="${START}", ATTR{$TYPE_ATTR}="Custom"
EOF
sudo udevadm control --reload

echo "charge mode: $(cat "$BAT/$TYPE_ATTR")"
echo "window: $(cat "$BAT/charge_control_start_threshold")-$(cat "$BAT/charge_control_end_threshold")%"
echo "rule: $RULE"
