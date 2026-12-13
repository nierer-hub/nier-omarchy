import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// Runs in every theme and stays idle unless the current theme's shell.toml has
// a [nier] section with enabled = "on". Then it swaps the NieR bar layout in
// (and the user's own back when the theme goes), and draws the moving
// background.
Item {
  id: root

  property var shell: null

  function option(key, fallback) {
    var value = Commons.Color.shellValues["nier." + key]
    return value === undefined || value === null ? fallback : String(value)
  }

  readonly property bool active: option("enabled", "off") === "on"
  readonly property bool drawBackground: active && option("background", "on") === "on"
  readonly property bool windowFx: active && option("window-fx", "on") === "on"
  // Super + N switches the ring off and on again; the choice is kept in a
  // marker file, so it outlasts the shell.
  property bool clickOff: false
  readonly property string clickOffFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
    + "/nier-omarchy/click-fx-off"
  readonly property bool clickFx: active && option("click-fx", "on") === "on" && !clickOff
  readonly property bool hub: active && option("menu", "on") === "on"
  readonly property bool launcher: active && option("launcher", "on") === "on"
  readonly property int fps: {
    var value = Number(option("fps", "60"))
    return isNaN(value) ? 60 : Math.max(1, Math.min(240, Math.round(value)))
  }

  // The script reads the theme from disk and decides for itself which layout
  // belongs, so asking again when nothing changed does nothing.
  readonly property string syncCommand: Quickshell.env("HOME") + "/.local/share/nier-omarchy/bin/nier-sync"

  onActiveChanged: syncDelay.restart()
  Component.onCompleted: syncDelay.restart()

  Timer {
    id: syncDelay
    interval: 250
    onTriggered: {
      if (sync.running) restart()
      else sync.running = true
    }
  }

  Process {
    id: sync
    command: [root.syncCommand]
  }

  Loader {
    active: root.drawBackground
    source: Qt.resolvedUrl("Background.qml")
    onLoaded: item.fps = Qt.binding(function() { return root.fps })
  }

  Loader {
    active: root.windowFx
    source: Qt.resolvedUrl("Fx.qml")
  }

  FileView {
    path: root.clickOffFile
    printErrors: false
    onLoaded: root.clickOff = true
    onLoadFailed: root.clickOff = false
  }
  Process { id: clickMark }
  IpcHandler {
    target: "nier.click"
    function toggle(): void {
      root.clickOff = !root.clickOff
      clickMark.command = ["sh", "-c", root.clickOff
        ? 'mkdir -p "$(dirname "$1")" && : > "$1"; notify-send -t 1500 "Click effect off"'
        : 'rm -f "$1"; notify-send -t 1500 "Click effect on"', "sh", root.clickOffFile]
      clickMark.running = true
    }
  }

  // The red ring on each click.
  Loader {
    active: root.clickFx
    source: Qt.resolvedUrl("Click.qml")
  }

  // The full-screen MENU (the Omarchy menu, system, power).
  Loader {
    active: root.hub
    source: Qt.resolvedUrl("hub/Hub.qml")
  }

  // The APPLICATIONS launcher: Super + A, or omarchy-shell nier.launcher toggle
  Loader {
    active: root.launcher
    source: Qt.resolvedUrl("hub/Launcher.qml")
  }
}
