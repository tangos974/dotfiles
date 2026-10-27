import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// Clone of omarchy.workspaces made monitor-aware: each screen's bar lists only
// the workspaces that live on that monitor (hypr/workspaces.lua deals the ten
// global numbers across screens), so the left screen shows 1-3, the next 4-6,
// and so on. Upstream always showed all of 1..10 on every bar.
BarWidget {
  id: root
  moduleName: "tang.workspaces"

  // One bar surface exists per screen; map it to Hyprland's monitor.
  readonly property var screenWindow: root.QsWindow ? root.QsWindow.window : null
  readonly property var monitor: screenWindow && screenWindow.screen ? Hyprland.monitorFor(screenWindow.screen) : null
  readonly property string monitorName: monitor ? String(monitor.name || "") : ""

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      if (values[i].id === id) return values[i]
    }

    return null
  }

  // Workspaces on this monitor, sorted by id. Falls back to upstream's global
  // 1..10 view when the monitor can't be resolved (or nothing is assigned).
  function workspaceIds() {
    var ids = []
    var values = Hyprland.workspaces.values
    var name = root.monitorName

    if (name !== "") {
      for (var i = 0; i < values.length; i++) {
        var ws = values[i]
        if (ws.id > 0 && ws.monitor && String(ws.monitor.name || "") === name) ids.push(ws.id)
      }
    }

    if (ids.length === 0) {
      ids = [1, 2, 3, 4, 5]
      for (var j = 0; j < values.length; j++) {
        var id = values[j].id
        if (id > 0 && id <= 10 && ids.indexOf(id) === -1) ids.push(id)
      }
    }

    ids.sort(function(left, right) { return left - right })
    return ids
  }

  function focusWorkspace(id) {
    if (!root.bar) return
    root.bar.run("hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ workspace = \"" + id + "\" })"))
  }

  readonly property real trailingGap: root.vertical ? 0 : Style.spaceReal(1.5)

  implicitWidth: grid.implicitWidth + trailingGap
  implicitHeight: grid.implicitHeight

  GridLayout {
    id: grid
    anchors.fill: parent
    anchors.rightMargin: root.trailingGap
    columns: root.vertical ? 1 : root.workspaceIds().length
    columnSpacing: root.vertical ? 0 : Style.space(1)
    rowSpacing: root.vertical ? Style.space(2) : 0

    Repeater {
      model: root.workspaceIds()

      WidgetButton {
        required property int modelData
        required property int index

        readonly property var workspace: root.workspaceById(modelData)
        readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0
        // Active on its own monitor, not just the globally focused one.
        readonly property bool focused: workspace !== null && workspace.active
        readonly property int label: modelData

        bar: root.bar
        text: focused ? "󱓻" : (label === 10 ? "0" : String(label))
        opacity: occupied || focused ? 1 : 0.5
        horizontalMargin: 6
        verticalPadding: 6
        fixedWidth: root.vertical ? root.barSize : Style.space(20)
        fixedHeight: root.barSize
        onPressed: function() { root.focusWorkspace(modelData) }
      }
    }
  }
}
