import QtQuick

// The Great Wave in place of the Omarchy wordmark, wherever Omarchy draws its
// Logo.qml: the boot splash / disk unlock prompt (the great-wave-splash
// mkinitcpio hook puts this file in the image), the login screen
// (great-wave-greeter) and the desktop's startup cover (the
// omarchy-launch-shell override). Only QtQuick is imported, because the boot
// image carries few QML modules.
//
// Each of them sizes this item for an 81x19 wordmark, centres it on the
// screen, and puts the password field (or progress bar) 40px under it, with
// the splash's message 24px under the field. The picture is drawn up from the
// item's bottom edge at its own 1280x864 when the screen has room, and the
// centred item is pushed down so the picture, the field and the message sit
// centred together.
Item {
  id: logo

  // The theme accent, which Omarchy sets. The picture keeps its own colours.
  property color color

  width: 810
  height: 190

  // The splash, the login screen and the cover centre different items: this
  // one itself, or the Loader holding it (shell/startup-cover.qml).
  readonly property Item centred: anchors.centerIn ? logo : parent

  // The picture, then 40 + 48 (field) + 24 + 20 (message) under it, with a
  // margin of at least 30 above and below.
  readonly property real below: 132
  readonly property real aspect: art.sourceSize.height > 0 ? art.sourceSize.width / art.sourceSize.height : 1280 / 864
  readonly property real artHeight: Math.max(0, Math.min(
    art.sourceSize.height > 0 ? art.sourceSize.height : 864,
    Window.height - below - 60,
    (Window.width - 80) / aspect))

  // Item centre to stack centre: the picture's bottom is the item's bottom.
  // Assigned rather than bound, as a Binding cannot target an anchors group.
  readonly property real offset: Math.max(0, (artHeight - height - below) / 2)

  function place() {
    if (centred && centred.anchors) centred.anchors.verticalCenterOffset = offset
  }

  onOffsetChanged: place()
  onCentredChanged: place()
  Component.onCompleted: place()

  Image {
    id: art

    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    source: "file:///usr/local/share/great-wave-splash/unlock.png"
    width: logo.artHeight * logo.aspect
    height: logo.artHeight
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true
  }
}
