import QtQuick
import qs.Ui

// Stands in for the omarchy.menu bar button, whose glyph is the Omarchy logo.
// Only the button lives here: the menu itself is still the packaged omarchy.menu
// plugin, so it keeps following Omarchy updates.
BarWidget {
  id: root
  moduleName: "tang.menu-button"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰞍" // nf-md-waves
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }
  }
}
