import QtQuick
import Quickshell.Wayland
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "nier.title"

  readonly property var toplevel: ToplevelManager.activeToplevel
  readonly property string title: toplevel ? (toplevel.title || toplevel.appId || "") : ""

  visible: title !== "" && !vertical
  implicitWidth: visible ? label.implicitWidth : 0
  implicitHeight: barSize

  NierLabel {
    id: label
    anchors.verticalCenter: parent.verticalCenter
    bar: root.bar
    bullet: true
    interactive: false
    text: root.title
    tooltipText: root.title
    maxTextWidth: Number(root.setting("maxWidth", 260))
  }
}
