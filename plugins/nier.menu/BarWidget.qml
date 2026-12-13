import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "nier.menu"
  implicitWidth: label.implicitWidth
  implicitHeight: barSize

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  NierLabel {
    id: label
    anchors.fill: parent
    bar: root.bar
    bullet: true
    text: strings.t("label")
    tooltipText: strings.t("tooltip")
    // Left click opens the NieR MENU; right click, the Omarchy menu.
    onPressed: function(button) {
      if (!root.bar) return
      if (button !== Qt.RightButton) root.bar.run("omarchy-shell -q nier.hub toggle")
      else if (!root.bar.shell || typeof root.bar.shell.toggle !== "function" || !root.bar.shell.toggle("omarchy.menu", JSON.stringify({ menu: "root" })))
        root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }
  }
}
