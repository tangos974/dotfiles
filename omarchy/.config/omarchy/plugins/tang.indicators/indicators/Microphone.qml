import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.Ui

// Microphone as an indicator. Muted is the default here (autostart.lua mutes
// everything at login), so the indicator lights up while a mic is LIVE and
// hides until hover while muted, like Stay awake. State follows the default
// source live through PipeWire; the click toggles EVERY capture source via
// mic-all.py (dock mic, laptop mic, webcam), same as the XF86AudioMicMute key.
BarIndicator {
  id: root

  readonly property var source: Pipewire.defaultAudioSource
  readonly property bool muted: source && source.audio ? source.audio.muted : false

  active: !muted
  activeText: "󰍬"
  inactiveText: "󰍭"
  activeTooltipText: "Microphones live · click to mute all"
  inactiveTooltipText: "Microphones muted · click to unmute"

  PwObjectTracker { objects: root.source ? [root.source] : [] }

  onPressed: function(b) {
    if (!root.bar) return
    if (b === Qt.MiddleButton) root.bar.run("omarchy-shell shell toggle omarchy.audio")
    else root.bar.run("mic-all.py toggle")
  }
}
