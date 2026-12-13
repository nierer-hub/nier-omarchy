import QtQuick
import qs.Commons
import qs.Commons as Commons

// One label in the NieR bar: an optional square bullet, letter-spaced capitals,
// and an optional second reading after a thin divider. A selected label turns
// into a solid block with dark text; a hovered one gets a pale fill that wipes
// in from the left.
//
// This file is copied into each nier.* widget by install.sh, since a plugin
// can only load QML from its own folder. Edit shared/NierLabel.qml.
Item {
  id: root

  property QtObject bar: null
  property string text: ""
  property string secondaryText: ""
  property bool bullet: false
  property bool selected: false
  property bool dimmed: false
  property bool alert: false
  property bool interactive: true
  property string tooltipText: ""
  // Widest the main text may get before it is cut short with an ellipsis; 0 for no limit.
  property real maxTextWidth: 0
  // Keeps the second reading from changing width as its digits change.
  property string secondaryWidthRef: ""
  // A share from 0 to 1 drawn as a short rule under the second reading; below 0 for none.
  property real meter: -1
  property real paddingX: Style.space(8)

  signal pressed(int button)
  signal wheelMoved(real delta)

  readonly property color ink: bar ? bar.barForeground : Commons.Color.foreground
  readonly property color paper: Commons.Color.background
  readonly property color textColor: selected ? paper : (alert ? Commons.Color.accent : ink)
  readonly property bool hovered: interactive && mouse.containsMouse

  // A condensed face reads closest to the game's lettering. Neither ships with
  // Omarchy, so the bar's own font is the usual result.
  readonly property string fontFamily: {
    var wanted = ["IBM Plex Sans Condensed", "TeX Gyre Heros Cn"]
    var have = Qt.fontFamilies()
    for (var i = 0; i < wanted.length; i++) if (have.indexOf(wanted[i]) !== -1) return wanted[i]
    return bar ? bar.fontFamily : Style.font.family
  }

  implicitWidth: row.implicitWidth + 2 * paddingX
  implicitHeight: bar ? bar.barSize : Style.bar.sizeHorizontal

  Item {
    id: plate
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: Math.min(parent.height - Style.space(8), Style.space(18))

    // Hover: a pale fill wiping in from the left.
    Rectangle {
      height: parent.height
      width: root.hovered && !root.selected ? parent.width : 0
      color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)
      Behavior on width {
        NumberAnimation {
          duration: Style.duration(root.hovered ? 160 : 110)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
      }
    }

    // Selected: a solid block.
    Rectangle {
      anchors.fill: parent
      color: root.ink
      opacity: root.selected ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(6)
    opacity: root.dimmed && !root.selected ? 0.4 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

    Rectangle {
      visible: root.bullet
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(5)
      height: width
      color: root.textColor
    }

    Text {
      id: label
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.text
      visible: text !== ""
      width: root.maxTextWidth > 0 ? Math.min(implicitWidth, root.maxTextWidth) : implicitWidth
      elide: Text.ElideRight
      color: root.textColor
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
      font.weight: Font.Medium
      font.capitalization: Font.AllUppercase
      font.letterSpacing: 1.2
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }
    }

    Rectangle {
      visible: root.secondaryText !== "" && root.text !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: 1
      height: Style.space(10)
      color: root.textColor
      opacity: 0.4
    }

    Item {
      visible: root.secondaryText !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(second.implicitWidth, secondRef.advanceWidth)
      height: second.implicitHeight

      Text {
        id: second
        anchors.right: parent.right
        textFormat: Text.PlainText
        text: root.secondaryText
        color: root.textColor
        opacity: root.alert || root.selected ? 1 : 0.75
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.2
      }

      TextMetrics {
        id: secondRef
        font: second.font
        text: root.secondaryWidthRef
      }

      Rectangle {
        visible: root.meter >= 0
        anchors.top: second.bottom
        anchors.topMargin: 1
        width: parent.width
        height: 1
        color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.25)

        Rectangle {
          height: parent.height
          width: parent.width * Math.max(0, Math.min(1, root.meter))
          color: root.textColor
          Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
        }
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.interactive || root.tooltipText !== ""
    hoverEnabled: true
    acceptedButtons: root.interactive ? Qt.LeftButton | Qt.MiddleButton | Qt.RightButton : Qt.NoButton
    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    onEntered: if (root.bar && root.tooltipText !== "") root.bar.showTooltip(root, root.tooltipText)
    onExited: if (root.bar) root.bar.hideTooltip(root)
    onClicked: function(event) {
      if (root.bar) root.bar.hideTooltip(root)
      root.pressed(event.button)
    }
    onWheel: function(event) {
      root.wheelMoved(event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x)
    }
  }
}
