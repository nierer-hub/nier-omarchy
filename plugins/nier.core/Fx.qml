import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// A burst of interference over a window as it opens and as it closes, drawn on
// a click-through layer above the windows. Hyprland still moves the window
// itself; this only plays over the place it lands in or leaves.
//
// The layer exists only while a burst is playing.
Item {
  id: root

  // Bursts under way: { key, monitor, x, y, w, h, closing, seed }, with x and y
  // measured from the monitor's corner.
  ListModel { id: bursts }
  property int nextKey: 1

  // Where each window was last seen, by address, so that a window that has
  // already gone can still have its place marked.
  property var seen: ({})
  // Addresses of windows that have opened and are waiting for Hyprland to say where.
  property var awaiting: []
  property int waits: 0

  function plain(address) {
    return String(address || "").toLowerCase().replace(/^0x/, "")
  }

  function monitorById(id) {
    var monitors = Hyprland.monitors.values
    for (var i = 0; i < monitors.length; i++) if (monitors[i].id === id) return monitors[i]
    return null
  }

  // The window's rectangle if it is one worth marking: mapped, on the
  // workspace its monitor is showing, not fullscreen, and not tiny.
  function placeOf(toplevel) {
    var info = toplevel ? toplevel.lastIpcObject : null
    if (!info || !info.at || !info.size || info.mapped === false || info.hidden === true) return null
    var monitor = monitorById(info.monitor)
    if (!monitor || !monitor.activeWorkspace || !info.workspace) return null
    var fullscreen = info.fullscreen === true || Number(info.fullscreen) > 0
    var width = Number(info.size[0]), height = Number(info.size[1])
    return {
      monitor: monitor.name,
      x: Number(info.at[0]) - monitor.x,
      y: Number(info.at[1]) - monitor.y,
      w: width,
      h: height,
      shown: info.workspace.id === monitor.activeWorkspace.id && !fullscreen && width >= 120 && height >= 80
    }
  }

  function remember() {
    var next = {}
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var place = placeOf(toplevels[i])
      if (place) next[plain(toplevels[i].address)] = place
    }
    root.seen = next
  }

  function burst(place, closing) {
    if (!place || !place.shown || Style.reduceMotion || bursts.count >= 6) return
    bursts.append({
      key: root.nextKey, monitor: place.monitor, x: place.x, y: place.y, w: place.w, h: place.h,
      closing: closing, seed: root.nextKey * 7 + (closing ? 3 : 0)
    })
    root.nextKey += 1
  }

  function finish(key) {
    for (var i = 0; i < bursts.count; i++) {
      if (bursts.get(i).key === key) { bursts.remove(i); return }
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (name === "openwindow") {
        root.awaiting = root.awaiting.concat([root.plain(String(event.data).split(",")[0])])
        root.waits = 0
        Hyprland.refreshToplevels()
        placing.restart()
      } else if (name === "closewindow") {
        var address = root.plain(String(event.data).split(",")[0])
        root.burst(root.seen[address], true)
        refresh.restart()
      } else if (name === "activewindowv2" || name === "movewindowv2" || name === "fullscreen"
                 || name === "changefloatingmode" || name === "workspacev2") {
        refresh.restart()
      }
    }
  }

  // Hyprland says a window has opened before it can say where, so the answer
  // is asked for a few times, a moment apart.
  Timer {
    id: placing
    interval: 25
    onTriggered: {
      root.remember()
      var left = []
      for (var i = 0; i < root.awaiting.length; i++) {
        var place = root.seen[root.awaiting[i]]
        if (place) root.burst(place, false)
        else left.push(root.awaiting[i])
      }
      root.waits += 1
      root.awaiting = root.waits < 8 ? left : []
      if (root.awaiting.length > 0) {
        Hyprland.refreshToplevels()
        restart()
      }
    }
  }

  // Keeps the remembered places current after windows move or change.
  Timer {
    id: refresh
    interval: 150
    onTriggered: {
      Hyprland.refreshToplevels()
      settle.restart()
    }
  }
  Timer {
    id: settle
    interval: 120
    onTriggered: root.remember()
  }

  Component.onCompleted: refresh.restart()

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panel
      required property var modelData

      readonly property var monitor: Hyprland.monitorFor(modelData)
      readonly property string monitorName: monitor ? monitor.name : ""

      screen: modelData
      visible: bursts.count > 0
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      mask: Region {}
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "nier-fx"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      Repeater {
        model: bursts

        Loader {
          required property var model

          active: model.monitor === panel.monitorName
          x: model.x
          y: model.y
          width: model.w
          height: model.h

          sourceComponent: Glitch {
            closing: model.closing
            seed: model.seed
            onFinished: root.finish(model.key)
          }
        }
      }
    }
  }
}
