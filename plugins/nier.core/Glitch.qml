import QtQuick
import qs.Commons
import qs.Commons as Commons

// A burst of interference over one window's rectangle: displaced bars that
// thin out, corner brackets that flicker and fade, and (when opening) a line
// scanning down. It jumps between a few frames rather than moving smoothly.
Item {
  id: root

  property bool closing: false
  property int seed: 0
  // 0 at the start of the burst, 1 at its end.
  property real progress: 0
  signal finished()

  readonly property int frames: closing ? 6 : 9
  readonly property int frame: Math.min(frames - 1, Math.floor(progress * frames))
  // The share of the burst that is over, a frame at a time.
  readonly property real stepped: frame / (frames - 1)
  readonly property color ink: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent

  // A steady pseudo-random number from 0 to 1; "still" ones keep their value
  // for the whole burst, the others change every frame.
  function still(k) {
    var s = Math.sin(seed * 12.9898 + k * 78.233) * 43758.5453
    return s - Math.floor(s)
  }
  function jitter(k) {
    var s = Math.sin(seed * 12.9898 + k * 78.233 + frame * 37.719) * 43758.5453
    return s - Math.floor(s)
  }

  NumberAnimation on progress {
    from: 0
    to: 1
    duration: Style.duration(root.closing ? 220 : 360)
    running: true
    onFinished: root.finished()
  }

  // A pale flash over the whole window: as it appears, or just before it goes.
  Rectangle {
    anchors.fill: parent
    color: root.ink
    opacity: (root.closing ? root.frame >= root.frames - 2 : root.frame < 2) ? 0.10 : 0
  }

  // Displaced bars, fewer with every frame when opening and more when closing.
  Repeater {
    model: 9

    Rectangle {
      required property int index

      readonly property bool thin: root.still(index * 7 + 2) < 0.6
      readonly property real threshold: root.closing ? 0.85 - root.stepped * 0.55 : 0.3 + root.stepped * 0.6

      visible: root.jitter(index * 7 + 6) > threshold
      height: thin ? 1 + Math.round(root.still(index * 7 + 3) * 3) : 6 + Math.round(root.still(index * 7 + 3) * 16)
      width: Math.round((0.2 + root.jitter(index * 7 + 4) * 0.8) * root.width)
      x: Math.round(root.jitter(index * 7 + 5) * (root.width - width) + (root.jitter(index * 7 + 1) - 0.5) * 56)
      y: Math.round(root.jitter(index * 7) * Math.max(0, root.height - height))
      color: index % 4 === 0 ? root.accent : root.ink
      opacity: thin ? 0.7 : 0.16
    }
  }

  // A line scanning down as the window opens; one closing on the middle as it goes.
  Rectangle {
    visible: !root.closing
    width: parent.width
    height: 2
    y: Math.round(root.stepped * (root.height - height))
    color: root.ink
    opacity: 0.55 * (1 - root.stepped)
  }
  Rectangle {
    visible: root.closing
    anchors.centerIn: parent
    width: Math.round(parent.width * (1 - root.stepped * 0.7))
    height: 1
    color: root.ink
    opacity: 0.7
  }

  // Brackets on the four corners, flickering out.
  Repeater {
    model: 4

    Item {
      required property int index

      readonly property bool atRight: index % 2 === 1
      readonly property bool atBottom: index >= 2
      readonly property real arm: Math.min(22, root.width / 4, root.height / 4)

      x: atRight ? root.width - arm : 0
      y: atBottom ? root.height - arm : 0
      width: arm
      height: arm
      opacity: (root.jitter(90 + index) > 0.25 ? 1 : 0.25) * (1 - root.stepped)

      Rectangle { y: parent.atBottom ? parent.height - 2 : 0; width: parent.width; height: 2; color: root.ink }
      Rectangle { x: parent.atRight ? parent.width - 2 : 0; width: 2; height: parent.height; color: root.ink }
    }
  }
}
