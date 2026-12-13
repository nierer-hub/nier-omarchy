import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons as Commons

// Pause-menu hub: a full-screen menu with OMARCHY / SYSTEM / POWER tabs, the
// first being the Omarchy menu (Super + Space) in this menu's style. It opens
// from the bar's SYSTEM label or from `omarchy-shell nier.hub toggle`.
Item {
    id: root
    property bool open: false
    property bool alive: false
    property int tab: 0
    property var targetScreen: null
    readonly property var tabs: ["OMARCHY", "SYSTEM", "POWER"]

    function focusedScreen() {
        const n = Hyprland.focusedMonitor?.name;
        return Quickshell.screens.find(s => s.name === n) ?? Quickshell.screens[0];
    }
    function show(t) {
        if (t !== undefined && t >= 0)
            tab = t;
        if (!open) {
            targetScreen = focusedScreen();
            alive = true;
            open = true;
        }
    }
    function hide() {
        open = false;
    }

    // The clock and network readings only run while the menu is on screen.
    Binding { target: Time; property: "active"; value: root.alive }
    Binding { target: Net; property: "active"; value: root.alive }

    // The Omarchy menu's rows are read ahead, so the first opening has them.
    Component.onCompleted: MenuData.warm()

    IpcHandler {
        target: "nier.hub"
        function toggle(): void {
            root.open ? root.hide() : root.show(-1);
        }
        function open(): void {
            root.show(-1);
        }
        function close(): void {
            root.hide();
        }
        function omarchy(): void {
            root.show(0);
        }
        function system(): void {
            root.show(1);
        }
        function power(): void {
            root.show(2);
        }
    }

    // ── Menu ──
    LazyLoader {
        active: root.alive

        PanelWindow {
            id: win
            screen: root.targetScreen
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "nier-hub"
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // Backdrop
            Rectangle {
                anchors.fill: parent
                color: Theme.inkDark
                opacity: root.open ? 0.72 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 350
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.hide()
            }

            Item {
                id: keys
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    Theme.keyUsed();
                    if (pageLoader.item && pageLoader.item.handleKey && pageLoader.item.handleKey(event)) {
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_Escape) {
                        root.hide();
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_E || event.key === Qt.Key_BracketRight || event.key === Qt.Key_Right) {
                        root.tab = (root.tab + 1) % root.tabs.length;
                    } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Q || event.key === Qt.Key_BracketLeft || event.key === Qt.Key_Left) {
                        root.tab = (root.tab + root.tabs.length - 1) % root.tabs.length;
                    } else if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + root.tabs.length) {
                        root.tab = event.key - Qt.Key_1;
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }

            readonly property real panelW: Math.min(1120, width * 0.72)
            readonly property real panelH: Math.min(640, height * 0.66)

            Item {
                id: layout
                width: win.panelW
                height: win.panelH + 120
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 10

                // Swallow clicks so the backdrop handler doesn't close the menu.
                MouseArea {
                    anchors.fill: parent
                }

                // Title
                Column {
                    id: titleCol
                    y: -8
                    spacing: 8
                    opacity: root.open ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 250
                        }
                    }
                    YText {
                        fullText: "MENU"
                        revealed: root.open
                        color: Theme.ink
                        font.pixelSize: Theme.display
                        font.weight: Font.Light
                        font.letterSpacing: Theme.widest
                    }
                    YText {
                        fullText: SysInfo.host + "  //  " + Time.dateNumeric
                        revealed: root.open
                        delay: 150
                        color: Theme.ink
                        opacity: 0.7
                        font.family: Theme.mono
                        font.pixelSize: Theme.caption
                        font.letterSpacing: Theme.spacing
                    }
                }

                // Tabs
                Row {
                    id: tabRow
                    anchors.right: parent.right
                    y: 8
                    spacing: 6
                    Repeater {
                        model: root.tabs
                        Item {
                            id: tabBtn
                            required property string modelData
                            required property int index
                            readonly property bool current: root.tab === index
                            width: 170
                            height: 40
                            opacity: root.open ? 1 : 0
                            transform: Translate {
                                y: root.open ? 0 : -16
                                Behavior on y {
                                    SequentialAnimation {
                                        PauseAnimation {
                                            duration: tabBtn.index * 60
                                        }
                                        NumberAnimation {
                                            duration: 300
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                            }
                            Behavior on opacity {
                                SequentialAnimation {
                                    PauseAnimation {
                                        duration: tabBtn.index * 60
                                    }
                                    NumberAnimation {
                                        duration: 250
                                    }
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                color: Theme.paper
                                border.color: Theme.ink
                                border.width: 1
                            }
                            Rectangle {
                                width: parent.width * (tabBtn.current || tm.containsMouse ? 1 : 0)
                                height: parent.height
                                color: Theme.ink
                                Behavior on width {
                                    NumberAnimation {
                                        duration: Theme.fast
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: tabBtn.modelData
                                color: tabBtn.current || tm.containsMouse ? Theme.paper : Theme.ink
                                font.family: Theme.font
                                font.pixelSize: Theme.body
                                font.letterSpacing: Theme.wide
                            }
                            Text {
                                x: 8
                                y: 3
                                text: (tabBtn.index + 1).toString()
                                color: tabBtn.current || tm.containsMouse ? Theme.paper : Theme.ink
                                opacity: 0.6
                                font.family: Theme.mono
                                font.pixelSize: Theme.micro
                            }
                            MouseArea {
                                id: tm
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.tab = tabBtn.index
                            }
                        }
                    }
                }
                // Indicator under the active tab
                Rectangle {
                    y: tabRow.y + 46
                    height: 3
                    width: 170
                    color: Theme.ink
                    x: tabRow.x + root.tab * 176
                    opacity: root.open ? 1 : 0
                    Behavior on x {
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutExpo
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 250
                        }
                    }
                }

                NierPanel {
                    id: panel
                    y: 70
                    width: parent.width
                    height: win.panelH
                    shown: root.open
                    title: root.tabs[root.tab]
                    subtitle: "SYS.MENU // " + (root.tab + 1).toString().padStart(2, "0") + "/" + root.tabs.length.toString().padStart(2, "0")
                    onClosed: if (!root.open)
                        root.alive = false

                    Loader {
                        id: pageLoader
                        anchors.fill: parent
                        sourceComponent: [menuPage, systemPage, powerPage][root.tab]
                        onLoaded: panel.pulse()
                    }
                }

                // Key hints
                Row {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: 18
                    opacity: root.open ? 0.85 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 400
                        }
                    }
                    Repeater {
                        model: (root.tab === 0 ? [["A-Z", "SEARCH"]] : []).concat([["←→", "SWITCH"], ["↑↓", "SELECT"], ["ENTER", "CONFIRM"], ["ESC", "BACK"]])
                        Row {
                            id: hintRow
                            required property var modelData
                            spacing: 6
                            Rectangle {
                                width: keyText.implicitWidth + 12
                                height: 20
                                color: Theme.ink
                                Text {
                                    id: keyText
                                    anchors.centerIn: parent
                                    text: hintRow.modelData[0]
                                    color: Theme.paper
                                    font.family: Theme.mono
                                    font.pixelSize: Theme.micro
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: hintRow.modelData[1]
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: Theme.caption
                                font.letterSpacing: Theme.spacing
                            }
                        }
                    }
                }
            }

            Component {
                id: menuPage
                MenuPage {
                    revealed: panel.revealed
                    onRequestClose: root.hide()
                }
            }
            Component {
                id: systemPage
                SystemPage {
                    revealed: panel.revealed
                }
            }
            Component {
                id: powerPage
                PowerPage {
                    revealed: panel.revealed
                    onRequestClose: root.hide()
                }
            }
        }
    }
}
