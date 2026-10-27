import QtQuick
import Quickshell.Io
import qs.Ui

// Read-aloud (speech-dispatcher -> FastKoko) as an indicator: lit while
// read-aloud is on. State comes from `tts-ctl json` ({"state": off|on|forced,
// "voice"}), re-read right after each click so the glyph flips instantly.
//   Left: on/off · Middle: force the picked voice · Right: pick a voice
BarIndicator {
  id: root

  property string state: "off"
  property string voice: ""

  active: state !== "off"
  activeText: "󰔊"
  inactiveText: "󰔋"
  activeTooltipText: "Read aloud on · " + voice + (state === "forced" ? " (forced)" : " (auto fr/en)")
    + "\nSUPER+ALT+R reads the selection\nLeft: off · Middle: force voice · Right: pick voice"
  inactiveTooltipText: "Read aloud off · click to enable"

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  function update(raw) {
    var data = extractData(raw)
    state = String(data.state || "off")
    voice = String(data.voice || "")
  }

  function act(command) {
    if (!root.bar) return
    root.bar.run(command)
    refreshQuick.restart()
    refreshLate.restart()
  }

  Process {
    id: statusProc
    command: ["bash", "-lc", "tts-ctl json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.update(text)
    }
  }

  Timer { id: refreshQuick; interval: 150; onTriggered: root.refresh() }
  Timer { id: refreshLate; interval: 1200; onTriggered: root.refresh() }
  Timer { interval: 60000; running: true; repeat: true; onTriggered: root.refresh() }

  Connections {
    target: root.indicatorHost
    ignoreUnknownSignals: true
    function onRefreshRequested() { root.refresh() }
  }

  Component.onCompleted: refresh()

  onPressed: function(b) {
    if (b === Qt.RightButton) root.act("omarchy-launch-tui --app-id=TUI.float tts-ctl voice")
    else if (b === Qt.MiddleButton) root.act("tts-ctl force")
    else root.act("tts-ctl toggle")
  }
}
