import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Takes no room of its own. It rules a thin line along the top and the bottom
// of the whole bar, each ending in a small square, like the frame around the
// game's menu headings.
BarWidget {
  id: root
  moduleName: "nier.frame"

  implicitWidth: 0
  implicitHeight: barSize

  readonly property color ink: bar ? bar.barForeground : Commons.Color.foreground
  readonly property real inset: Style.space(8)

  // Where this widget sits in the bar's window, so the rules can start at the
  // window's edge whatever comes before the widget.
  property real originX: 0
  property real spanWidth: 0

  function measure() {
    var window = root.QsWindow.window
    if (!window) return
    var origin = root.mapToItem(null, 0, 0)
    if (origin.x !== root.originX) root.originX = origin.x
    if (window.width !== root.spanWidth) root.spanWidth = window.width
  }

  // The widget is not told when the slots before it change size, so it looks.
  Timer {
    interval: 1000
    running: !root.vertical
    repeat: true
    triggeredOnStart: true
    onTriggered: root.measure()
  }

  Item {
    visible: !root.vertical && root.spanWidth > 0
    x: -root.originX + root.inset
    width: root.spanWidth - 2 * root.inset
    height: root.height

    Repeater {
      model: 2

      Item {
        required property int index
        y: index === 0 ? 2 : parent.height - 3
        width: parent.width
        height: 1

        Rectangle { anchors.fill: parent; color: root.ink; opacity: 0.45 }
        Rectangle { x: 0; y: -1; width: 3; height: 3; color: root.ink; opacity: 0.9 }
        Rectangle { x: parent.width - 3; y: -1; width: 3; height: 3; color: root.ink; opacity: 0.9 }
      }
    }
  }
}
