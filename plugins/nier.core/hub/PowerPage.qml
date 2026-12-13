import QtQuick
import Quickshell

Item {
    id: root
    property bool revealed: false
    property int current: 0
    property int confirming: -1   // index awaiting confirmation, -1 = none
    property bool confirmYes: false
    signal requestClose

    readonly property var actions: [
        {
            label: "LOCK",
            hint: "L",
            desc: "Seal the terminal. Authentication will be required to resume operation.",
            cmd: ["omarchy-system-lock"]
        },
        {
            label: "SUSPEND",
            hint: "S",
            desc: "Enter low-power standby. Current state is preserved in memory.",
            cmd: ["systemctl", "suspend"]
        },
        {
            label: "LOG OUT",
            hint: "O",
            desc: "Terminate the current session. All running processes will be closed.",
            cmd: ["omarchy", "system", "logout"]
        },
        {
            label: "REBOOT",
            hint: "R",
            desc: "Restart the unit. Memory will be cleared and the system re-initialised.",
            cmd: ["omarchy", "system", "reboot"]
        },
        {
            label: "SHUT DOWN",
            hint: "P",
            desc: "Cease all functions and power down. Unsaved data will be lost.",
            cmd: ["omarchy", "system", "shutdown"]
        }
    ]

    function ask(i) {
        current = i;
        confirmYes = false;
        confirming = i;
    }
    function execute() {
        const a = actions[confirming];
        confirming = -1;
        requestClose();
        // Let the menu start closing before the action runs.
        runTimer.cmd = a.cmd;
        runTimer.start();
    }
    Timer {
        id: runTimer
        property var cmd: []
        interval: 450
        onTriggered: Quickshell.execDetached(cmd)
    }

    function handleKey(e) {
        if (confirming >= 0) {
            if (e.key === Qt.Key_Escape) {
                confirming = -1;
            } else if (e.key === Qt.Key_Left || e.key === Qt.Key_Right || e.key === Qt.Key_Up || e.key === Qt.Key_Down || e.key === Qt.Key_Tab) {
                confirmYes = !confirmYes;
            } else if (e.key === Qt.Key_Y) {
                execute();
            } else if (e.key === Qt.Key_N) {
                confirming = -1;
            } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                if (confirmYes)
                    execute();
                else
                    confirming = -1;
            }
            return true; // modal
        }
        if (e.key === Qt.Key_Down || e.key === Qt.Key_J) {
            current = (current + 1) % actions.length;
            return true;
        }
        if (e.key === Qt.Key_Up || e.key === Qt.Key_K) {
            current = (current + actions.length - 1) % actions.length;
            return true;
        }
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
            ask(current);
            return true;
        }
        for (let i = 0; i < actions.length; i++) {
            if (e.text && e.text.toUpperCase() === actions[i].hint) {
                ask(i);
                return true;
            }
        }
        return false;
    }

    Column {
        id: list
        x: 36
        width: parent.width * 0.42
        spacing: 10
        Repeater {
            model: root.actions
            SelectRow {
                required property var modelData
                required property int index
                width: list.width
                height: 44
                label: modelData.label
                hint: "[" + modelData.hint + "]"
                fontSize: Theme.row
                selected: root.current === index
                revealed: root.revealed
                revealDelay: index * 60
                accent: index === root.actions.length - 1 ? Theme.alert : Theme.ink
                onEntered: if (root.confirming < 0)
                    root.current = index
                onActivated: root.ask(index)
            }
        }
    }

    // Description pane
    Item {
        anchors.left: list.right
        anchors.leftMargin: 40
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Rectangle {
            width: 2
            height: parent.height
            color: Theme.ink
            opacity: 0.3
        }
        Column {
            x: 24
            width: parent.width - 24
            spacing: 14
            YText {
                fullText: root.actions[root.current].label
                revealed: root.revealed
                font.pixelSize: Theme.heading
                font.weight: Font.Light
                font.letterSpacing: Theme.widest
            }
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.ink
                opacity: 0.5
            }
            YText {
                width: parent.width
                wrapMode: Text.WordWrap
                fullText: root.actions[root.current].desc
                revealed: root.revealed
                delay: 100
                stepMs: 12
                caret: true
                font.pixelSize: Theme.body
                font.letterSpacing: Theme.tight
                lineHeight: 1.4
            }
        }
    }

    // ── Confirm dialog ──
    Rectangle {
        anchors.fill: parent
        anchors.margins: -26
        color: Theme.paper
        opacity: root.confirming >= 0 ? 0.6 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.confirming = -1
        }
    }
    NierPanel {
        id: dialog
        anchors.centerIn: parent
        width: 520
        height: 230
        shown: root.confirming >= 0
        visible: shown || busy
        title: "CONFIRM"
        subtitle: "WARNING"
        titleColor: Theme.paper
        bgOpacity: 1

        MouseArea {
            anchors.fill: parent
        }
        YText {
            id: q
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            fullText: root.confirming >= 0 ? "EXECUTE \"" + root.actions[root.confirming].label + "\"?" : ""
            revealed: dialog.revealed
            font.pixelSize: Theme.title
            font.letterSpacing: Theme.wide
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            spacing: 60
            SelectRow {
                width: 160
                label: "YES"
                hint: "[Y]"
                selected: root.confirmYes
                revealed: dialog.revealed
                onEntered: root.confirmYes = true
                onActivated: root.execute()
            }
            SelectRow {
                width: 160
                label: "NO"
                hint: "[N]"
                selected: !root.confirmYes
                revealed: dialog.revealed
                revealDelay: 60
                onEntered: root.confirmYes = false
                onActivated: root.confirming = -1
            }
        }
    }
}
