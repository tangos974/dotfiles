import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.Ui

// Microphone mute as an indicator: lit while muted (a mode you turned on),
// hidden until hover otherwise, like Stay awake. State follows the default
// source live through PipeWire; the click mutes EVERY capture source via
// mic-all.py (dock mic, laptop mic, webcam), same as the XF86AudioMicMute key.
BarIndicator {
  id: root

  readonly property var source: Pipewire.defaultAudioSource
  readonly property bool muted: source && source.audio ? source.audio.muted : false

  active: muted
  activeText: "󰍭"
  inactiveText: "󰍬"
  activeTooltipText: "Microphones muted · click to unmute"
  inactiveTooltipText: "Mute all microphones"

  PwObjectTracker { objects: root.source ? [root.source] : [] }

  onPressed: function(b) {
    if (!root.bar) return
    if (b === Qt.MiddleButton) root.bar.run("omarchy-shell shell toggle omarchy.audio")
    else root.bar.run("mic-all.py toggle")
  }
}
