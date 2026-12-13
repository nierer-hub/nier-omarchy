pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root
    property string name: "OFFLINE"
    property string kind: ""
    readonly property bool connected: kind !== ""
    // Set by the menu while it is on screen.
    property bool active: false

    Process {
        id: proc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show", "--active"]
        environment: ({
                LANG: "C.UTF-8",
                LC_ALL: "C.UTF-8"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(l => l && !/:(loopback|bridge)$/.test(l));
                if (lines.length === 0) {
                    root.name = "OFFLINE";
                    root.kind = "";
                    return;
                }
                const idx = lines[0].lastIndexOf(":");
                root.name = lines[0].substring(0, idx).replace(/\\:/g, ":").toUpperCase();
                const t = lines[0].substring(idx + 1);
                root.kind = t.indexOf("wireless") >= 0 ? "WLAN" : t.indexOf("ethernet") >= 0 ? "LAN" : t.toUpperCase();
            }
        }
    }
    Timer {
        interval: 15000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
