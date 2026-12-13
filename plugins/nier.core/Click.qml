import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// A red ring that spreads from the pointer on each left click, anywhere on
// the desktop. With the pod pointer it comes off the antenna, whose tip is the
// pointer's hotspot. The click itself is not touched: the theme's hyprland.lua
// has Hyprland announce each press as a "nierclick x y" event, and this draws
// over the place in one small click-through window, which is moved to each
// click and shown only while the ring is spreading. A click made before the
// last ring has gone takes the ring with it.
Item {
  id: root

  // The side of the window: the ring at its widest, and a little air.
  readonly property int box: 52

  // The click being drawn: its screen, and where on it.
  property var screen: null
  property real px: 0
  property real py: 0
  property bool live: false
  // How far the ring has spread, 0 to 1.
  property real spread: 0

  function screenAt(x, y) {
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) {
      var s = screens[i]
      if (x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height) return s
    }
    return null
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event || String(event.name) !== "custom" || Style.reduceMotion) return
      var parts = String(event.data).split(" ")
      if (parts[0] !== "nierclick" || parts.length < 3) return
      var x = Number(parts[1]), y = Number(parts[2])
      if (isNaN(x) || isNaN(y)) return
      var screen = root.screenAt(x, y)
      if (!screen) return
      root.screen = screen
      root.px = x - screen.x
      root.py = y - screen.y
      root.live = true
      spreading.restart()
    }
  }

  NumberAnimation {
    id: spreading
    target: root
    property: "spread"
    from: 0
    to: 1
    duration: 380
    easing.type: Easing.OutCubic
    onFinished: root.live = false
  }

  PanelWindow {
    screen: root.screen
    visible: root.live
    anchors { top: true; left: true }
    margins.left: root.px - root.box / 2
    margins.top: root.py - root.box / 2
    implicitWidth: root.box
    implicitHeight: root.box
    color: "transparent"
    mask: Region {}
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "nier-click"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
      readonly property real size: 6 + 40 * root.spread
      anchors.centerIn: parent
      width: size
      height: size
      radius: size / 2
      color: "transparent"
      border.color: Commons.Color.accent
      border.width: 2
      opacity: 1 - root.spread
    }
    // A second, slower ring inside the first.
    Rectangle {
      readonly property real size: 4 + 22 * root.spread
      anchors.centerIn: parent
      width: size
      height: size
      radius: size / 2
      color: "transparent"
      border.color: Commons.Color.accent
      border.width: 1
      opacity: 0.7 * (1 - root.spread)
    }
  }
}
