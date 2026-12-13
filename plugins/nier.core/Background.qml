import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// The moving part of the background: a transparent layer over the wallpaper
// with thin lines drifting across it, a faint band sweeping down, and small
// marks that appear on the grid and fade. It takes the desktop's clicks, so
// that double-clicking the wallpaper no longer opens Omarchy's background
// picker (the theme has the one still); a right double-click still opens the
// theme switcher.
//
// Everything is placed from one clock that advances with the display's
// frames, held to at most fps updates a second. Positions are kept to a
// fraction of a pixel and the edges are smoothed, so slow lines glide rather
// than step from one pixel to the next.
Item {
  id: root

  property int fps: 60

  // A steady pseudo-random number from 0 to 1 for a whole number.
  function noise(n) {
    var s = Math.sin(n * 127.1 + 311.7) * 43758.5453
    return s - Math.floor(s)
  }

  // Eased 0 to 1, slow at both ends.
  function ease(t) {
    var c = Math.max(0, Math.min(1, t))
    return c * c * (3 - 2 * c)
  }

  // offset and length are shares of the screen; speed is in pixels a second.
  readonly property var lines: [
    { vertical: false, offset: 0.12, start: 0.05, length: 0.42, speed: 3.0, alpha: 0.16 },
    { vertical: false, offset: 0.37, start: 0.55, length: 0.40, speed: -2.2, alpha: 0.12 },
    { vertical: false, offset: 0.58, start: 0.00, length: 1.00, speed: 4.5, alpha: 0.07 },
    { vertical: false, offset: 0.81, start: 0.30, length: 0.30, speed: -5.5, alpha: 0.18 },
    { vertical: true, offset: 0.22, start: 0.10, length: 0.35, speed: 2.6, alpha: 0.12 },
    { vertical: true, offset: 0.66, start: 0.00, length: 1.00, speed: -3.4, alpha: 0.06 },
    { vertical: true, offset: 0.90, start: 0.50, length: 0.38, speed: 5.0, alpha: 0.14 }
  ]

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panel
      required property var modelData

      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "nier-background"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onDoubleClicked: function(mouse) {
          if (mouse.button === Qt.RightButton)
            Util.execArgv(["omarchy-shell", "shell", "summon", "omarchy.image-picker", JSON.stringify({ source: "themes" })])
        }
      }

      readonly property var monitor: Hyprland.monitorFor(modelData)
      readonly property bool covered: !!monitor && !!monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen
      // Stands still with animations turned off, and under a fullscreen window.
      readonly property bool moving: !Style.reduceMotion && !covered

      readonly property color ink: Commons.Color.foreground
      readonly property real grid: 32
      // Seconds since the layer appeared, counted only while it moves.
      property real clock: 0

      // Time waiting to be added to the clock at the next update.
      property real pending: 0

      FrameAnimation {
        running: panel.moving && panel.visible
        onTriggered: {
          // A long gap (the screen was off, the shell stalled) counts as one
          // short step, so nothing jumps when it resumes.
          panel.pending += Math.min(frameTime, 0.1)
          // The small allowance keeps a display running at the cap from
          // dropping every other frame to rounding.
          if (panel.pending >= 1 / Math.max(1, root.fps) - 0.0005) {
            panel.clock += panel.pending
            panel.pending = 0
          }
        }
      }

      Item {
        id: scene
        anchors.fill: parent
        clip: true

        // A faint band sweeping from top to bottom every 40 seconds.
        Rectangle {
          width: parent.width
          height: 140
          y: (panel.clock % 40) / 40 * (scene.height + 2 * height) - height
          gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(panel.ink.r, panel.ink.g, panel.ink.b, 0) }
            GradientStop { position: 0.5; color: Qt.rgba(panel.ink.r, panel.ink.g, panel.ink.b, 0.03) }
            GradientStop { position: 1.0; color: Qt.rgba(panel.ink.r, panel.ink.g, panel.ink.b, 0) }
          }
        }

        // Thin lines drifting across, each wrapping round when it leaves.
        Repeater {
          model: root.lines

          Rectangle {
            required property var modelData

            readonly property real span: modelData.vertical ? scene.width : scene.height
            readonly property real travel: {
              var p = (modelData.offset * span + modelData.speed * panel.clock) % span
              return p < 0 ? p + span : p
            }

            color: panel.ink
            opacity: modelData.alpha
            antialiasing: true
            x: modelData.vertical ? travel : Math.round(modelData.start * scene.width)
            y: modelData.vertical ? Math.round(modelData.start * scene.height) : travel
            width: modelData.vertical ? 1 : Math.round(modelData.length * scene.width)
            height: modelData.vertical ? Math.round(modelData.length * scene.height) : 1
          }
        }

        // Marks that come up on the grid, hold, and fade, each on its own
        // beat and in a new place every time.
        Repeater {
          model: 6

          Mark {
            required property int index

            readonly property real period: 9 + index * 2.3
            readonly property real elapsed: panel.clock + index * 3.7
            readonly property int round: Math.floor(elapsed / period)
            readonly property real share: (elapsed % period) / period
            readonly property int seed: index * 17 + round * 31

            unit: panel.grid
            kind: Math.floor(root.noise(seed + 3) * 4) % 4
            ink: index === 0 ? Commons.Color.accent : panel.ink
            x: Math.floor(root.noise(seed + 1) * Math.max(1, Math.floor(scene.width / panel.grid) - 4) + 1) * panel.grid
            y: Math.floor(root.noise(seed + 2) * Math.max(1, Math.floor(scene.height / panel.grid) - 3) + 2) * panel.grid
            // In over the first tenth, held, out by three quarters, then away.
            opacity: 0.55 * (share < 0.1 ? root.ease(share / 0.1) : (share < 0.6 ? 1 : root.ease((0.75 - share) / 0.15)))
            visible: opacity > 0
          }
        }
      }
    }
  }
}
