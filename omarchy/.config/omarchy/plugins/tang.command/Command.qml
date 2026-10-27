import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// Like Omarchy's built-in `type: command` bar module, with one difference:
// the status command is re-run right after a click, so a toggle button
// updates instantly instead of waiting for the next poll.
//
// Settings on the shell.json layout entry (several instances allowed):
//   name          instance label (tooltips, logs)
//   status        command run with bash -lc; prints plain text or Waybar
//                 JSON {"text","tooltip","class"} ("class": "active" lights
//                 the accent colour, "off"/"disconnected"/"muted" dim)
//                 NOTE: the key is "status", not "exec": an entry with "exec"
//                 is claimed by the built-in command module instead of this.
//   interval      seconds between status runs (0 = only at start and clicks)
//   icon          static glyph when status prints no text
//   tooltip       static tooltip when the JSON has none
//   onClick / onMiddleClick / onRightClick   shell commands
BarWidget {
  id: root
  moduleName: "tang.command"

  readonly property string statusCmd: String(setting("status", ""))
  readonly property int intervalSeconds: Number(setting("interval", 0))

  property string statusText: ""
  property string statusTooltip: ""
  property string statusClass: ""

  readonly property string label: statusText !== "" ? statusText : String(setting("icon", ""))
  readonly property bool isActive: statusClass === "active"
  readonly property bool isDimmed: ["off", "disconnected", "muted", "disabled"].indexOf(statusClass) !== -1

  function apply(output) {
    var data = Util.parseModuleJson(output)
    statusText = data.text !== undefined ? String(data.text) : ""
    statusTooltip = data.tooltip !== undefined ? String(data.tooltip) : ""
    statusClass = data["class"] !== undefined ? String(data["class"]) : ""
  }

  function refresh() {
    if (root.statusCmd === "" || proc.running) return
    proc.running = true
  }

  function runAction(key) {
    var command = String(setting(key, ""))
    if (command === "" || !root.bar) return
    root.bar.run(command)
    // Re-read right after the action lands, and once more for slow ones.
    refreshQuick.restart()
    refreshLate.restart()
  }

  Process {
    id: proc
    command: ["bash", "-lc", root.statusCmd]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.apply(text)
    }
  }

  Timer {
    interval: Math.max(1, root.intervalSeconds) * 1000
    running: root.statusCmd !== "" && root.intervalSeconds > 0
    repeat: true
    onTriggered: root.refresh()
  }

  Timer { id: refreshQuick; interval: 150; onTriggered: root.refresh() }
  Timer { id: refreshLate; interval: 1200; onTriggered: root.refresh() }

  Component.onCompleted: refresh()
  onStatusCmdChanged: refresh()

  visible: label !== ""
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.label
    active: root.isActive
    dimmed: root.isDimmed
    tooltipText: root.statusTooltip !== "" ? root.statusTooltip : String(root.setting("tooltip", root.setting("name", "")))
    onPressed: function(b) {
      if (b === Qt.RightButton) root.runAction("onRightClick")
      else if (b === Qt.MiddleButton) root.runAction("onMiddleClick")
      else root.runAction("onClick")
    }
  }
}
