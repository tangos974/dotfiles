import QtQuick
import Quickshell.Io
import qs.Ui

// Since Omarchy 4.5 only the built-in bar is handed the notification service,
// so this asks it over IPC. omarchy-toggle-notification-silencing refreshes
// the indicators itself, whichever way it was triggered.
BarIndicator {
  id: root

  property bool dnd: false

  active: dnd
  activeText: "󰂛"
  inactiveText: "󰂛"
  activeTooltipText: "Allow Notifications"
  inactiveTooltipText: "Silence Notifications"

  function refresh() {
    if (!statusProc.running) statusProc.running = true
    else statusProc.again = true
  }

  Component.onCompleted: refresh()

  Connections {
    target: root.indicatorHost
    ignoreUnknownSignals: true
    function onRefreshRequested() { root.refresh() }
  }

  Process {
    id: statusProc
    property bool again: false
    command: ["omarchy-shell", "notifications", "isDnd"]
    stdout: SplitParser {
      // Anything else is the IPC call failing, which says nothing about the state.
      onRead: function(line) {
        var text = String(line).trim()
        if (text === "on" || text === "off") root.dnd = text === "on"
      }
    }
    onExited: function() {
      if (again) {
        again = false
        root.refresh()
      }
    }
  }

  onPressed: function() {
    if (root.bar) root.bar.run("omarchy-toggle-notification-silencing")
  }
}
