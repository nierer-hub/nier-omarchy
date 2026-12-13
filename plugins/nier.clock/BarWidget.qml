import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "nier.clock"
  implicitWidth: label.implicitWidth
  implicitHeight: barSize

  property date now: new Date()
  property bool alternate: false

  readonly property var locale: Qt.locale(Commons.I18n.formatLocale)
  readonly property string timeFormat: String(setting("format", "HH:mm"))
  readonly property string dateFormat: String(setting("dateFormat", "ddd dd.MM"))
  readonly property string dateFormatAlt: String(setting("dateFormatAlt", "yyyy.MM.dd"))

  // Ticks on the minute. Counted from epoch time, so the hour that repeats
  // when daylight saving ends cannot give a negative wait.
  Timer {
    id: tick
    running: true
    repeat: false
    function arm() {
      interval = 60000 - (Date.now() % 60000) + 20
      restart()
    }
    onTriggered: {
      root.now = new Date()
      arm()
    }
    Component.onCompleted: arm()
  }

  NierLabel {
    id: label
    anchors.fill: parent
    bar: root.bar
    text: root.now.toLocaleString(root.locale, root.timeFormat)
    secondaryText: root.now.toLocaleString(root.locale, root.alternate ? root.dateFormatAlt : root.dateFormat)
    tooltipText: root.now.toLocaleDateString(root.locale, Locale.LongFormat)
    onPressed: function(button) {
      root.now = new Date()
      root.alternate = !root.alternate
    }
  }
}
