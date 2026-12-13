import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Workspaces as two-digit numbers. The one on show sits in a solid block that
// slides along the row when the workspace changes; empty ones are dimmed.
BarWidget {
  id: root
  moduleName: "nier.workspaces"

  // Every monitor has workspaces 1-10 of its own, which Hyprland numbers in a
  // block of ten per monitor: 1-10, 11-20, and so on (see Omarchy's
  // default/hypr/monitor-workspaces.lua). Each bar shows its own monitor's
  // block, numbered 1-10.
  readonly property int slots: 10

  readonly property var monitor: {
    var window = root.QsWindow.window
    var screen = window ? window.screen : null
    return screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor
  }
  readonly property string monitorName: root.monitor ? root.monitor.name : ""

  // Connector -> block, from the file Hyprland keeps them in.
  property var blocks: ({})

  function readBlocks(text) {
    var next = {}
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var fields = lines[i].split("\t")
      if (fields.length >= 3 && fields[1] !== "") next[fields[1]] = parseInt(fields[0], 10)
    }
    root.blocks = next
  }

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/monitors/workspaces"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readBlocks(text())
    onLoadFailed: root.readBlocks("")
  }

  function blockOf(id) { return Math.floor((id - 1) / root.slots) }
  function slotOf(id) { return (id - 1) % root.slots + 1 }

  readonly property int activeId: root.monitor && root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : -1

  // Until Hyprland has written the file, the workspace a monitor shows is in
  // its own block.
  readonly property int block: {
    var known = root.blocks[root.monitorName]
    if (known !== undefined) return known
    return root.activeId > 0 ? root.blockOf(root.activeId) : 0
  }

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) if (values[i].id === id) return values[i]
    return null
  }

  // The first five of the monitor's own, and any of the rest that exist. After
  // them come workspaces that are only visiting from an unplugged monitor.
  readonly property var ids: {
    var base = root.block * root.slots
    var own = [base + 1, base + 2, base + 3, base + 4, base + 5]
    var guests = []
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id <= 0) continue
      if (root.blockOf(id) === root.block) {
        if (own.indexOf(id) === -1) own.push(id)
      } else if (values[i].monitor && values[i].monitor.name === root.monitorName) {
        guests.push(id)
      }
    }
    own.sort(function(left, right) { return left - right })
    guests.sort(function(left, right) { return left - right })
    return own.concat(guests)
  }
  readonly property int activeIndex: ids.indexOf(activeId)

  function focusWorkspace(id) {
    if (root.blockOf(id) === root.block) {
      Hyprland.dispatch("o.workspaces.focus(" + root.slotOf(id) + ", \"" + root.monitorName + "\")")
    } else {
      Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })")
    }
  }

  // A wheel notch moves one entry along the row, holding at either end.
  property real wheelAccumulator: 0

  function scrollWorkspaces(delta) {
    var wheel = Util.wheelSteps(root.wheelAccumulator, delta)
    root.wheelAccumulator = wheel.remainder
    if (wheel.steps === 0 || root.activeIndex === -1) return
    var target = root.ids[Util.clamp(root.activeIndex - wheel.steps, 0, root.ids.length - 1)]
    if (target !== root.activeId) root.focusWorkspace(target)
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      // Quickshell credits every workspace switch to the focused monitor and
      // only learns a moved or renumbered workspace by asking.
      var switched = name === "workspacev2" && root.monitor !== null && root.monitor.focused
      if (switched || name === "moveworkspacev2" || name === "changeworkspaceid") {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
      }
    }
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property real slotWidth: Style.space(24)
  readonly property real edge: Style.space(4)
  readonly property color ink: bar ? bar.barForeground : Commons.Color.foreground
  // The same face as the bar's other labels (see shared/NierLabel.qml).
  readonly property string fontFamily: {
    var wanted = ["IBM Plex Sans Condensed", "TeX Gyre Heros Cn"]
    var have = Qt.fontFamilies()
    for (var i = 0; i < wanted.length; i++) if (have.indexOf(wanted[i]) !== -1) return wanted[i]
    return bar ? bar.fontFamily : Style.font.family
  }

  visible: !vertical
  implicitWidth: vertical ? 0 : ids.length * slotWidth + 2 * edge
  implicitHeight: barSize

  // The block under the workspace on show.
  Rectangle {
    visible: root.activeIndex >= 0
    x: root.edge + Math.max(0, root.activeIndex) * root.slotWidth
    anchors.verticalCenter: parent.verticalCenter
    width: root.slotWidth
    height: Math.min(parent.height - Style.space(8), Style.space(18))
    color: root.ink
    Behavior on x {
      NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
  }

  Row {
    x: root.edge
    height: parent.height

    Repeater {
      model: root.ids

      Item {
        id: slot
        required property int modelData
        required property int index

        readonly property var workspace: root.workspaceById(modelData)
        readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0
        readonly property bool shown: modelData === root.activeId
        readonly property int number: root.slotOf(modelData)

        width: root.slotWidth
        height: parent.height

        // Hover: a pale fill wiping in from the left.
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          height: Math.min(parent.height - Style.space(8), Style.space(18))
          width: area.containsMouse && !slot.shown ? parent.width : 0
          color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)
          Behavior on width {
            NumberAnimation {
              duration: Style.duration(area.containsMouse ? 160 : 110)
              easing.type: Easing.Bezier
              easing.bezierCurve: Style.easeOut
            }
          }
        }

        // A thin divider before every slot but the first.
        Rectangle {
          visible: slot.index > 0 && !slot.shown && slot.index - 1 !== root.activeIndex
          anchors.verticalCenter: parent.verticalCenter
          width: 1
          height: Style.space(8)
          color: root.ink
          opacity: 0.25
        }

        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: (slot.number < 10 ? "0" : "") + slot.number
          color: slot.shown ? Commons.Color.background : root.ink
          opacity: slot.shown || slot.occupied ? 1 : 0.4
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          font.weight: Font.Medium
          font.letterSpacing: 1
          Behavior on color { ColorAnimation { duration: Style.duration(140) } }
          Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
        }

        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onEntered: if (root.bar) root.bar.showTooltip(slot, strings.t("tooltip").arg(slot.number))
          onExited: if (root.bar) root.bar.hideTooltip(slot)
          onClicked: {
            if (root.bar) root.bar.hideTooltip(slot)
            if (!slot.shown) root.focusWorkspace(slot.modelData)
          }
          onWheel: function(event) { root.scrollWorkspaces(event.angleDelta.y) }
        }
      }
    }
  }
}
