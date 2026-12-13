pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root
    // Consumers increment `users` while they display stats; polling stops at 0.
    property int users: 0
    readonly property bool active: users > 0

    property real cpu: 0
    property real _lastIdle: 0
    property real _lastTotal: 0
    property real memUsed: 0
    property real memTotal: 1
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0
    property real diskUsed: 0
    property real diskTotal: 1
    readonly property real disk: diskTotal > 0 ? diskUsed / diskTotal : 0
    property real uptimeSec: 0
    property string host: ""
    property string kernel: ""
    property string os: ""
    property real temp: 0

    function gb(b) {
        return (b / 1073741824).toFixed(1);
    }
    readonly property string memText: gb(memUsed) + " / " + gb(memTotal) + " GB"
    readonly property string diskText: gb(diskUsed) + " / " + gb(diskTotal) + " GB"
    readonly property string uptimeText: {
        const d = Math.floor(uptimeSec / 86400);
        const h = Math.floor(uptimeSec % 86400 / 3600);
        const m = Math.floor(uptimeSec % 3600 / 60);
        return (d > 0 ? d + "D " : "") + h + "H " + m.toString().padStart(2, "0") + "M";
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            const m = text().match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/);
            if (!m)
                return;
            const s = m.slice(1).map(Number);
            const idle = s[3] + s[4];
            const total = s.reduce((a, b) => a + b, 0);
            if (root._lastTotal > 0 && total > root._lastTotal)
                root.cpu = 1 - (idle - root._lastIdle) / (total - root._lastTotal);
            root._lastIdle = idle;
            root._lastTotal = total;
        }
    }
    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const total = parseInt(t.match(/MemTotal:\s+(\d+)/)?.[1] ?? 0);
            const avail = parseInt(t.match(/MemAvailable:\s+(\d+)/)?.[1] ?? 0);
            if (total > 0) {
                root.memTotal = total * 1024;
                root.memUsed = (total - avail) * 1024;
            }
        }
    }
    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: root.uptimeSec = parseFloat(text().split(" ")[0]) || 0
    }
    FileView {
        path: "/proc/sys/kernel/hostname"
        onLoaded: root.host = text().trim().toUpperCase()
    }
    FileView {
        path: "/proc/sys/kernel/osrelease"
        onLoaded: root.kernel = text().trim()
    }
    FileView {
        path: "/etc/os-release"
        onLoaded: root.os = (text().match(/^PRETTY_NAME="?([^"\n]*)"?/m)?.[1] ?? "LINUX").toUpperCase()
    }
    Process {
        id: dfProc
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("\n")[1]?.trim().split(/\s+/) ?? [];
                if (parts.length >= 2) {
                    root.diskTotal = parseInt(parts[0]);
                    root.diskUsed = parseInt(parts[1]);
                }
            }
        }
    }
    Process {
        id: tempProc
        command: ["sh", "-c", "cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: root.temp = (parseInt(text.trim()) || 0) / 1000
        }
    }

    Timer {
        interval: 1500
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: {
            statFile.reload();
            memFile.reload();
            uptimeFile.reload();
            tempProc.running = true;
        }
    }
    Timer {
        interval: 30000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: dfProc.running = true
    }
}
