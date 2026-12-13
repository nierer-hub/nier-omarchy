import QtQuick

// One small geometric mark, built from plain rectangles so its lines stay a
// crisp pixel wide. kind: 0 square, 1 cross, 2 corner bracket, 3 tick ruler.
Item {
  id: root

  property int kind: 0
  property color ink: "white"
  property real unit: 32

  width: kind === 3 ? unit * 3 : unit
  height: unit

  // Square: an outline with a filled centre.
  Rectangle {
    visible: root.kind === 0
    anchors.centerIn: parent
    width: root.unit * 0.5
    height: width
    color: "transparent"
    border.width: 1
    border.color: root.ink

    Rectangle {
      anchors.centerIn: parent
      width: Math.round(parent.width * 0.4)
      height: width
      color: root.ink
    }
  }

  // Cross.
  Rectangle { visible: root.kind === 1; anchors.centerIn: parent; width: root.unit * 0.6; height: 1; color: root.ink }
  Rectangle { visible: root.kind === 1; anchors.centerIn: parent; width: 1; height: root.unit * 0.6; color: root.ink }

  // Corner bracket.
  Rectangle { visible: root.kind === 2; width: root.unit * 0.6; height: 1; color: root.ink }
  Rectangle { visible: root.kind === 2; width: 1; height: root.unit * 0.6; color: root.ink }
  Rectangle { visible: root.kind === 2; x: root.unit * 0.25; y: root.unit * 0.25; width: 3; height: 3; color: root.ink }

  // Tick ruler: a baseline with a tick every eighth of its length.
  Rectangle { visible: root.kind === 3; y: parent.height / 2; width: parent.width; height: 1; color: root.ink }
  Repeater {
    model: root.kind === 3 ? 9 : 0

    Rectangle {
      required property int index
      x: Math.round(index * (root.width - 1) / 8)
      y: root.height / 2 - height
      width: 1
      height: index % 4 === 0 ? 8 : 4
      color: root.ink
    }
  }
}
