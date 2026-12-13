import QtQuick

Item {
    id: root
    property bool revealed: false

    Component.onCompleted: SysInfo.users++
    Component.onDestruction: SysInfo.users--

    function handleKey(e) {
        return false;
    }

    component Gauge: Item {
        id: g
        property string label
        property string detail
        property real value
        property int order
        property bool warn: value > 0.85
        width: parent.width
        height: 58

        YText {
            id: gl
            fullText: g.label
            revealed: root.revealed
            delay: g.order * 90
            font.pixelSize: Theme.body
            font.letterSpacing: Theme.wide
        }
        Text {
            anchors.right: parent.right
            text: Math.round(g.value * 100).toString().padStart(3, "0") + "%"
            color: g.warn ? Theme.alert : Theme.ink
            font.family: Theme.mono
            font.pixelSize: Theme.row
            opacity: root.revealed ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 300
                }
            }
        }
        SegBar {
            id: bar
            anchors.top: gl.bottom
            anchors.topMargin: 8
            segments: 32
            segWidth: (g.width - 31 * spacing) / 32
            segHeight: 12
            value: g.value
            revealed: root.revealed
            color: g.warn ? Theme.alert : Theme.ink
        }
        Text {
            anchors.top: bar.bottom
            anchors.topMargin: 4
            anchors.right: parent.right
            text: g.detail
            color: Theme.ink
            opacity: 0.6
            font.family: Theme.mono
            font.pixelSize: Theme.micro
        }
    }

    Column {
        id: gauges
        width: parent.width * 0.56
        spacing: 12
        Gauge {
            label: "PROCESSOR"
            detail: SysInfo.temp > 0 ? "TEMP " + SysInfo.temp.toFixed(0) + "°C" : ""
            value: SysInfo.cpu
            order: 0
        }
        Gauge {
            label: "MEMORY"
            detail: SysInfo.memText
            value: SysInfo.mem
            order: 1
        }
        Gauge {
            label: "STORAGE"
            detail: SysInfo.diskText
            value: SysInfo.disk
            order: 2
        }
        Gauge {
            label: "POWER CELL"
            detail: Battery.status
            value: Battery.available ? Battery.percentage : 1
            warn: Battery.low
            order: 3
        }
    }

    // ── Unit data ──
    Column {
        anchors.left: gauges.right
        anchors.leftMargin: 40
        anchors.right: parent.right
        spacing: 0

        Rectangle {
            width: parent.width
            height: 28
            color: Theme.ink
            YText {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                fullText: "UNIT DATA"
                revealed: root.revealed
                color: Theme.paper
                font.pixelSize: Theme.label
                font.letterSpacing: Theme.wide
            }
        }
        Repeater {
            model: ["HOST", "SYSTEM", "KERNEL", "UPTIME", "NETWORK", "LINK"]
            Item {
                id: dataRow
                required property var modelData
                required property int index
                width: parent.width
                height: 34
                Rectangle {
                    anchors.fill: parent
                    color: Theme.ink
                    opacity: dataRow.index % 2 ? 0.05 : 0
                }
                YText {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    fullText: dataRow.modelData
                    revealed: root.revealed
                    delay: 200 + dataRow.index * 70
                    font.pixelSize: Theme.caption
                    font.letterSpacing: Theme.spacing
                    opacity: 0.7
                }
                YText {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - 120)
                    elide: Text.ElideLeft
                    horizontalAlignment: Text.AlignRight
                    fullText: [SysInfo.host, SysInfo.os, SysInfo.kernel, SysInfo.uptimeText, Net.name, Net.kind || "NONE"][dataRow.index]
                    revealed: root.revealed
                    delay: 260 + dataRow.index * 70
                    font.family: Theme.mono
                    font.pixelSize: Theme.label
                    font.letterSpacing: Theme.tight
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.ink
                    opacity: 0.2
                }
            }
        }
        Item {
            width: 1
            height: 24
        }
        // Status readout
        Row {
            spacing: 10
            Rectangle {
                width: 10
                height: 10
                anchors.verticalCenter: parent.verticalCenter
                color: SysInfo.cpu > 0.85 || Battery.low ? Theme.alert : Theme.ink
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation {
                        to: 0.2
                        duration: 600
                    }
                    NumberAnimation {
                        to: 1
                        duration: 600
                    }
                }
            }
            YText {
                fullText: SysInfo.cpu > 0.85 ? "STATUS: HIGH LOAD" : Battery.low ? "STATUS: POWER LOW" : "STATUS: ALL SYSTEMS NOMINAL"
                revealed: root.revealed
                delay: 700
                caret: true
                font.family: Theme.mono
                font.pixelSize: Theme.label
                font.letterSpacing: Theme.spacing
            }
        }
    }
}
