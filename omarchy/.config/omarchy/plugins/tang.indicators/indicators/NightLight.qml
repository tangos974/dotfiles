import QtQuick
import Quickshell.Io
import qs.Ui

// Since Omarchy 4.5 only the built-in bar is handed the night light service,
// so this asks hyprsunset directly, the way omarchy-toggle-nightlight --status
// does: anything under 6000K counts as on.
BarIndicator {
  id: root

  property bool nightlight: false

  active: nightlight
  activeText: "󰔎"
  inactiveText: "󰔎"
  activeTooltipText: "Day Light"
  inactiveTooltipText: "Night Light"

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  Component.onCompleted: refresh()

  Connections {
    target: root.indicatorHost
    ignoreUnknownSignals: true
    function onRefreshRequested() { root.refresh() }
  }

  // The keybinding and menu toggles only notify the built-in service.
  Timer {
    interval: 10000
    repeat: true
    running: true
    onTriggered: root.refresh()
  }

  // The temperature is taken as it is read: the exit can be reported before
  // the output has arrived. Without hyprsunset, hyprctl fails (and prints a
  // socket path full of digits), which is all the exit code is used for.
  Process {
    id: statusProc
    stdout: SplitParser {
      onRead: function(line) {
        var text = String(line).trim()
        if (/^[0-9]+$/.test(text)) root.nightlight = Number(text) < 6000
      }
    }
    command: ["hyprctl", "hyprsunset", "temperature"]
    onExited: function(exitCode) {
      if (exitCode !== 0) root.nightlight = false
    }
  }

  onPressed: function() {
    if (root.bar) root.bar.run("omarchy-toggle-nightlight; omarchy-shell -q omarchy.indicators refresh")
  }
}
