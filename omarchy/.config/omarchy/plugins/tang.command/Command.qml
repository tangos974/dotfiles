import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// A Waybar "custom module" for the Omarchy bar. One plugin, many instances:
// each shell.json layout entry carries its own settings:
//
//   name          label used in tooltips/logs
//   icon          static glyph when exec prints nothing (or no exec)
//   icons         glyph tiers picked by the JSON "percentage" (0..100)
//   exec          command run with bash -lc; prints plain text or Waybar
//                 JSON: {"text","tooltip","class","percentage"}
//   interval      seconds between exec runs (0 = run once at startup)
//   tooltip       static tooltip when the JSON has none
//   onClick / onMiddleClick / onRightClick   shell commands
//   activeClasses highlight (bar accent colour) when "class" is one of these
//   dimClasses    dim when "class" is one of these
BarWidget {
  id: root
  moduleName: "tang.command"

  readonly property string execCmd: String(setting("exec", ""))
  readonly property int intervalSeconds: Number(setting("interval", 0))

  property string execText: ""
  property string execTooltip: ""
  property string execClass: ""
  property real execPercentage: -1

  function pickIcon() {
    var icons = setting("icons", null)
    if (icons && icons.length > 0 && root.execPercentage >= 0) {
      var index = Math.min(icons.length - 1, Math.floor(root.execPercentage / 100 * icons.length))
      return String(icons[index])
    }
    return String(setting("icon", ""))
  }

  readonly property string label: execText !== "" ? execText : pickIcon()

  function listed(list) {
    return execClass !== "" && list && typeof list.length === "number" && list.indexOf(execClass) !== -1
  }

  readonly property bool isActive: listed(setting("activeClasses", ["warning", "critical", "connected", "forced"]))
  readonly property bool isDimmed: listed(setting("dimClasses", ["off", "disconnected", "muted", "noswap", "disabled", "unreadable"]))

  function apply(output) {
    var text = String(output || "").trim()
    try {
      var json = JSON.parse(text)
      execText = json.text !== undefined ? String(json.text) : ""
      execTooltip = json.tooltip !== undefined ? String(json.tooltip) : ""
      execClass = json["class"] !== undefined ? String(json["class"]) : ""
      execPercentage = json.percentage !== undefined ? Number(json.percentage) : -1
    } catch (error) {
      execText = text
      execTooltip = ""
      execClass = ""
      execPercentage = -1
    }
  }

  function refresh() {
    if (root.execCmd === "" || proc.running) return
    proc.running = true
  }

  function runAction(key) {
    var command = String(setting(key, ""))
    if (command === "" || !root.bar) return
    root.bar.run(command)
    // Re-read state once the action had a moment to land.
    refreshSoon.restart()
  }

  Process {
    id: proc
    command: ["bash", "-lc", root.execCmd]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.apply(text)
    }
  }

  Timer {
    interval: Math.max(1, root.intervalSeconds) * 1000
    running: root.execCmd !== "" && root.intervalSeconds > 0
    repeat: true
    onTriggered: root.refresh()
  }

  Timer {
    id: refreshSoon
    interval: 800
    onTriggered: root.refresh()
  }

  Component.onCompleted: refresh()
  onExecCmdChanged: refresh()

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
    tooltipText: root.execTooltip !== "" ? root.execTooltip : String(root.setting("tooltip", root.setting("name", "")))
    onPressed: function(b) {
      if (b === Qt.RightButton) root.runAction("onRightClick")
      else if (b === Qt.MiddleButton) root.runAction("onMiddleClick")
      else root.runAction("onClick")
    }
  }
}
