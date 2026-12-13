import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

// Item-menu style app launcher: list on the left, monochrome icon + details on the right.
// Open it with: omarchy-shell nier.launcher toggle
Item {
    id: root
    property bool open: false
    property bool alive: false
    property var targetScreen: null

    // On the given screen, or the focused one.
    function show(screen) {
        if (open)
            return;
        const n = Hyprland.focusedMonitor?.name;
        targetScreen = screen ?? Quickshell.screens.find(s => s.name === n) ?? Quickshell.screens[0];
        alive = true;
        open = true;
    }
    function hide() {
        open = false;
    }

    IpcHandler {
        target: "nier.launcher"
        function toggle(): void {
            root.open ? root.hide() : root.show();
        }
        function open(): void {
            root.show();
        }
        function close(): void {
            root.hide();
        }
    }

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
            WlrLayershell.namespace: "nier-launcher"
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            property string query: ""
            readonly property var apps: {
                const q = query.toLowerCase();
                const all = DesktopEntries.applications.values.filter(a => !a.noDisplay);
                const res = q === "" ? all : all.filter(app => {
                    const name = app.name.toLowerCase();
                    let ni = 0;
                    for (let si = 0; si < q.length; ++si) {
                        const idx = name.indexOf(q[si], ni);
                        if (idx < 0)
                            return false;
                        ni = idx + 1;
                    }
                    return true;
                });
                return res.slice().sort((a, b) => {
                    if (q !== "") {
                        const as = a.name.toLowerCase().startsWith(q) ? 0 : 1;
                        const bs = b.name.toLowerCase().startsWith(q) ? 0 : 1;
                        if (as !== bs)
                            return as - bs;
                    }
                    return a.name.localeCompare(b.name);
                });
            }
            readonly property var currentApp: apps[list.currentIndex] ?? null

            function launch(app) {
                if (!app)
                    return;
                app.execute();
                root.hide();
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.inkDark
                opacity: root.open ? 0.72 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 300
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.hide()
            }

            NierPanel {
                id: panel
                anchors.centerIn: parent
                width: Math.min(980, win.width * 0.66)
                height: Math.min(600, win.height * 0.66)
                shown: root.open
                title: "APPLICATIONS"
                subtitle: win.apps.length.toString().padStart(3, "0") + " ENTRIES  //  ENTER LAUNCH  ESC BACK"
                onClosed: if (!root.open)
                    root.alive = false
                onOpened: input.forceActiveFocus()

                MouseArea {
                    anchors.fill: parent
                }

                // ── Left: search + list ──
                Item {
                    id: leftCol
                    width: parent.width * 0.5
                    height: parent.height

                    Item {
                        id: searchBox
                        x: 30
                        width: parent.width - 30
                        height: 40
                        Rectangle {
                            anchors.fill: parent
                            color: Theme.paperDark
                            opacity: 0.7
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 2
                            color: Theme.ink
                        }
                        Text {
                            id: prompt
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "SEARCH >"
                            color: Theme.ink
                            opacity: 0.7
                            font.family: Theme.font
                            font.pixelSize: Theme.label
                            font.letterSpacing: Theme.spacing
                        }
                        TextInput {
                            id: input
                            anchors.left: prompt.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.ink
                            font.family: Theme.mono
                            font.pixelSize: Theme.row
                            selectionColor: Theme.ink
                            selectedTextColor: Theme.paper
                            // The field shows its own thin caret whenever it takes focus,
                            // whatever cursorVisible was set to, so it is given an empty
                            // one; the block below is the only caret drawn.
                            cursorDelegate: Item {}
                            focus: true
                            onTextChanged: {
                                win.query = text;
                                list.currentIndex = 0;
                            }
                            // Block caret
                            Rectangle {
                                x: input.cursorRectangle.x + 1
                                y: (input.height - height) / 2
                                width: 9
                                height: 17
                                color: Theme.ink
                                SequentialAnimation on opacity {
                                    loops: Animation.Infinite
                                    NumberAnimation {
                                        to: 0
                                        duration: 1
                                    }
                                    PauseAnimation {
                                        duration: 480
                                    }
                                    NumberAnimation {
                                        to: 1
                                        duration: 1
                                    }
                                    PauseAnimation {
                                        duration: 480
                                    }
                                }
                            }
                            Keys.onPressed: event => {
                                Theme.keyUsed();
                                const k = event.key;
                                if (k === Qt.Key_Escape) {
                                    if (input.text !== "")
                                        input.text = "";
                                    else
                                        root.hide();
                                } else if (k === Qt.Key_Down || (k === Qt.Key_J && event.modifiers & Qt.ControlModifier) || k === Qt.Key_Tab) {
                                    list.incrementCurrentIndex();
                                } else if (k === Qt.Key_Up || (k === Qt.Key_K && event.modifiers & Qt.ControlModifier) || k === Qt.Key_Backtab) {
                                    list.decrementCurrentIndex();
                                } else if (k === Qt.Key_PageDown) {
                                    list.currentIndex = Math.min(list.count - 1, list.currentIndex + 8);
                                } else if (k === Qt.Key_PageUp) {
                                    list.currentIndex = Math.max(0, list.currentIndex - 8);
                                } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                                    if (list.currentItem)
                                        list.currentItem.trigger();
                                } else {
                                    return;
                                }
                                event.accepted = true;
                            }
                        }
                    }

                    ListView {
                        id: list
                        anchors.top: searchBox.bottom
                        anchors.topMargin: 16
                        anchors.bottom: parent.bottom
                        x: 0
                        width: parent.width
                        leftMargin: 30
                        clip: true
                        spacing: 6
                        model: win.apps
                        currentIndex: 0
                        boundsBehavior: Flickable.StopAtBounds
                        highlight: Item {}
                        highlightMoveDuration: 120
                        highlightRangeMode: ListView.ApplyRange
                        preferredHighlightBegin: 60
                        preferredHighlightEnd: height - 60

                        delegate: SelectRow {
                            required property var modelData
                            required property int index
                            width: list.width - 30
                            height: 38
                            label: modelData.name
                            hint: (index + 1).toString().padStart(3, "0")
                            selected: ListView.isCurrentItem
                            revealed: panel.revealed
                            revealDelay: Math.min(index, 12) * 28
                            onEntered: list.currentIndex = index
                            onActivated: win.launch(modelData)
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: list.count === 0 && panel.revealed
                            text: "NO MATCHING DATA"
                            color: Theme.ink
                            opacity: 0.6
                            font.family: Theme.font
                            font.pixelSize: Theme.body
                            font.letterSpacing: Theme.wide
                        }
                    }
                }

                // ── Right: detail ──
                Item {
                    anchors.left: leftCol.right
                    anchors.leftMargin: 30
                    anchors.right: parent.right
                    height: parent.height

                    Rectangle {
                        width: 2
                        height: parent.height
                        color: Theme.ink
                        opacity: 0.3
                    }

                    Column {
                        x: 26
                        width: parent.width - 26
                        spacing: 10

                        // Icon in a bracketed frame
                        Item {
                            width: 120
                            height: 120
                            Rectangle {
                                anchors.fill: parent
                                color: Theme.paperDark
                                opacity: 0.6
                            }
                            Repeater {
                                model: 4
                                Rectangle {
                                    required property int index
                                    width: 14
                                    height: 2
                                    color: Theme.ink
                                    x: index % 2 === 0 ? 0 : 106
                                    y: index < 2 ? 0 : 118
                                }
                            }
                            Repeater {
                                model: 4
                                Rectangle {
                                    required property int index
                                    width: 2
                                    height: 14
                                    color: Theme.ink
                                    x: index % 2 === 0 ? 0 : 118
                                    y: index < 2 ? 0 : 106
                                }
                            }
                            IconImage {
                                id: icon
                                anchors.centerIn: parent
                                implicitSize: 72
                                source: win.currentApp ? Quickshell.iconPath(win.currentApp.icon, "application-x-executable") : ""
                                visible: false
                            }
                            MultiEffect {
                                id: iconFx
                                source: icon
                                anchors.fill: icon
                                // Toned into the palette, and lifted so that dark icons
                                // still read on the dark panel.
                                saturation: -1.0
                                brightness: 0.3
                                colorization: 0.7
                                colorizationColor: Theme.ink
                                contrast: 0.1
                                opacity: panel.revealed ? 1 : 0
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 300
                                    }
                                }
                            }
                            // Scan line sweeping over the icon on selection change
                            Rectangle {
                                id: scan
                                width: parent.width
                                height: 2
                                color: Theme.ink
                                opacity: 0
                            }
                            ParallelAnimation {
                                id: scanAnim
                                NumberAnimation {
                                    target: scan
                                    property: "y"
                                    from: 0
                                    to: 118
                                    duration: 260
                                    easing.type: Easing.InOutQuad
                                }
                                SequentialAnimation {
                                    NumberAnimation {
                                        target: scan
                                        property: "opacity"
                                        to: 0.8
                                        duration: 40
                                    }
                                    PauseAnimation {
                                        duration: 180
                                    }
                                    NumberAnimation {
                                        target: scan
                                        property: "opacity"
                                        to: 0
                                        duration: 40
                                    }
                                }
                                NumberAnimation {
                                    target: iconFx
                                    property: "scale"
                                    from: 0.85
                                    to: 1
                                    duration: 260
                                    easing.type: Easing.OutBack
                                }
                            }
                            Connections {
                                target: list
                                function onCurrentIndexChanged() {
                                    scanAnim.restart();
                                }
                            }
                        }

                        YText {
                            width: parent.width
                            elide: Text.ElideRight
                            fullText: win.currentApp ? win.currentApp.name.toUpperCase() : "—"
                            revealed: panel.revealed
                            font.pixelSize: Theme.heading
                            font.weight: Font.Light
                            font.letterSpacing: Theme.wide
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
                            maximumLineCount: 3
                            fullText: win.currentApp ? (win.currentApp.comment || win.currentApp.genericName || "No description available.") : ""
                            revealed: panel.revealed
                            stepMs: 10
                            delay: 60
                            font.pixelSize: Theme.body
                            font.letterSpacing: Theme.tight
                            lineHeight: 1.35
                        }
                        Item {
                            width: 1
                            height: 8
                        }
                        Repeater {
                            model: [["TYPE", win.currentApp ? (win.currentApp.runInTerminal ? "TERMINAL" : "GRAPHICAL") : ""], ["CATEGORY", win.currentApp ? (win.currentApp.categories.filter(c => !/^(GTK|Qt|KDE|GNOME)$/.test(c))[0] ?? "—").toUpperCase() : ""], ["ID", win.currentApp ? win.currentApp.id : ""]]
                            Item {
                                id: meta
                                required property var modelData
                                required property int index
                                width: parent.width
                                height: 26
                                Rectangle {
                                    anchors.fill: parent
                                    color: Theme.ink
                                    opacity: meta.index % 2 ? 0 : 0.06
                                }
                                Text {
                                    x: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: meta.modelData[0]
                                    color: Theme.ink
                                    opacity: 0.7
                                    font.family: Theme.font
                                    font.pixelSize: Theme.micro
                                    font.letterSpacing: Theme.spacing
                                }
                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, parent.width - 110)
                                    elide: Text.ElideMiddle
                                    text: meta.modelData[1]
                                    color: Theme.ink
                                    font.family: Theme.mono
                                    font.pixelSize: Theme.caption
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
