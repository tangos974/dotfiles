import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui

// Since Omarchy 4.5 only the built-in bar is handed the idle service, so this
// reads what the service itself persists: the stay-awake state file. The
// service watches the same directory, so omarchy-toggle-idle drives both.
BarIndicator {
  id: root

  readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/omarchy/indicators"
  property bool stayAwake: false

  active: stayAwake
  activeText: "󰅶"
  inactiveText: "󰅶"
  activeTooltipText: "Allow Idle Lock & Screensaver"
  inactiveTooltipText: "Stay Awake"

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

  FileView {
    id: stateDirWatcher
    path: root.stateDir
    watchChanges: true
    printErrors: false
    onFileChanged: root.refresh()
  }

  Process {
    id: statusProc
    property bool again: false
    command: ["test", "-f", root.stateDir + "/stay-awake"]
    onExited: function(exitCode) {
      root.stayAwake = exitCode === 0
      stateDirWatcher.reload()
      if (again) {
        again = false
        root.refresh()
      }
    }
  }

  Process {
    id: toggleProc
    command: ["omarchy-toggle-idle"]
    onExited: root.refresh()
  }

  onPressed: function() {
    if (!toggleProc.running) toggleProc.running = true
  }
}
