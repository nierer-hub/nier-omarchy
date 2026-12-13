import QtQuick

// YoRHa-style window. Opening: a line draws out from the centre, the frame
// expands vertically from it with a glitch burst, then `revealed` turns on so
// children can type themselves in. Closing: the frame pixel-dissolves, then the
// line retracts and `closed()` fires.
Item {
    id: root
    property bool shown: false
    property string title: ""
    property string subtitle: ""
    property bool showHeader: true
    property real headerHeight: 34
    property real padding: 20
    property real bgOpacity: 0.95
    property color titleColor: Theme.paper
    default property alias content: body.data
    readonly property alias body: body

    property bool revealed: false
    readonly property bool busy: openAnim.running || closeAnim.running || pulseAnim.running
    signal opened
    signal closed

    property real lineProgress: 0
    property real openProgress: 0
    property real glitch: 0
    property real dissolve: 0
    property real fxTime: 0

    function pulse() {
        if (shown && !openAnim.running && !closeAnim.running)
            pulseAnim.restart();
    }

    onShownChanged: {
        if (shown) {
            closeAnim.stop();
            openAnim.restart();
        } else {
            openAnim.stop();
            pulseAnim.stop();
            revealed = false;
            closeAnim.restart();
        }
    }
    Component.onCompleted: if (shown)
        openAnim.restart()

    SequentialAnimation {
        id: openAnim
        ScriptAction {
            script: {
                root.dissolve = 0;
                root.revealed = false;
            }
        }
        NumberAnimation {
            target: root
            property: "lineProgress"
            to: 1
            duration: 190
            easing.type: Easing.OutCubic
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "openProgress"
                to: 1
                duration: 300
                easing.type: Easing.OutExpo
            }
            NumberAnimation {
                target: root
                property: "glitch"
                from: 1
                to: 0
                duration: 460
                easing.type: Easing.OutQuad
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: 120
                }
                ScriptAction {
                    script: {
                        root.revealed = true;
                        root.opened();
                    }
                }
            }
        }
    }

    SequentialAnimation {
        id: closeAnim
        ParallelAnimation {
            SequentialAnimation {
                NumberAnimation {
                    target: root
                    property: "glitch"
                    to: 0.8
                    duration: 120
                }
                NumberAnimation {
                    target: root
                    property: "glitch"
                    to: 0.2
                    duration: 360
                }
            }
            NumberAnimation {
                target: root
                property: "dissolve"
                from: 0
                to: 1
                duration: 520
                easing.type: Easing.InQuad
            }
        }
        ScriptAction {
            script: {
                root.glitch = 0;
                root.openProgress = 0;
            }
        }
        NumberAnimation {
            target: root
            property: "lineProgress"
            to: 0
            duration: 170
            easing.type: Easing.InCubic
        }
        ScriptAction {
            script: {
                root.dissolve = 0;
                root.closed();
            }
        }
    }

    SequentialAnimation {
        id: pulseAnim
        NumberAnimation {
            target: root
            property: "glitch"
            from: 0.7
            to: 0
            duration: 300
            easing.type: Easing.OutQuad
        }
    }

    NumberAnimation on fxTime {
        from: 0
        to: 1000
        duration: 1000000
        loops: Animation.Infinite
        running: root.busy
    }

    // The seam line
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * root.lineProgress
        height: 2
        color: Theme.ink
        visible: root.lineProgress > 0 && (root.openProgress < 0.02 || root.dissolve >= 1)
    }
    // Little end caps on the seam
    Repeater {
        model: 2
        Rectangle {
            required property int index
            width: 6
            height: 6
            color: Theme.ink
            anchors.verticalCenter: parent.verticalCenter
            x: root.width / 2 + (index === 0 ? -1 : 1) * root.width * root.lineProgress / 2 - 3
            visible: root.lineProgress > 0 && root.openProgress < 0.02
        }
    }

    Item {
        id: frame
        width: parent.width
        height: Math.max(2, parent.height * root.openProgress)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        visible: root.openProgress > 0

        Item {
            id: fx
            width: root.width
            height: root.height
            y: (frame.height - root.height) / 2

            layer.enabled: root.glitch > 0.001 || root.dissolve > 0.001
            layer.effect: ShaderEffect {
                property real time: root.fxTime
                property real glitch: root.glitch
                property real dissolve: root.dissolve
                property real cellSize: 14
                property size resolution: Qt.size(fx.width, fx.height)
                property color inkColor: Theme.ink
                fragmentShader: Qt.resolvedUrl("nierfx.frag.qsb")
            }

            // Drop shadow
            Rectangle {
                x: 8
                y: 8
                width: parent.width
                height: parent.height
                color: Theme.inkDark
                opacity: 0.25
            }
            Rectangle {
                anchors.fill: parent
                color: Theme.paper
                opacity: root.bgOpacity
            }
            // Faint horizontal ruling
            Column {
                anchors.fill: parent
                anchors.topMargin: root.showHeader ? root.headerHeight + 8 : 8
                spacing: 7
                clip: true
                Repeater {
                    model: Math.max(0, Math.ceil(fx.height / 8))
                    Rectangle {
                        width: fx.width
                        height: 1
                        color: Theme.ink
                        opacity: 0.035
                    }
                }
            }
            // Inner border with corner blocks
            Rectangle {
                id: border
                anchors.fill: parent
                anchors.margins: 6
                color: "transparent"
                border.color: Theme.ink
                border.width: 1
                opacity: 0.6
            }
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    width: 7
                    height: 7
                    color: Theme.ink
                    x: (index % 2 === 0) ? border.x - 3 : border.x + border.width - 4
                    y: (index < 2) ? border.y - 3 : border.y + border.height - 4
                }
            }

            // Header strip
            Rectangle {
                id: header
                visible: root.showHeader
                x: 6
                y: 6
                width: parent.width - 12
                height: root.headerHeight
                color: Theme.ink

                Rectangle {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    rotation: 45
                    color: Theme.paper
                }
                YText {
                    x: 30
                    anchors.verticalCenter: parent.verticalCenter
                    fullText: root.title
                    revealed: root.revealed
                    color: root.titleColor
                    font.pixelSize: Theme.row
                    font.weight: Font.Medium
                    font.letterSpacing: Theme.wide
                }
                YText {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    fullText: root.subtitle
                    revealed: root.revealed
                    delay: 120
                    color: Theme.paper
                    opacity: 0.75
                    font.family: Theme.mono
                    font.pixelSize: Theme.caption
                    font.letterSpacing: Theme.spacing
                }
            }

            Item {
                id: body
                anchors.fill: parent
                anchors.topMargin: (root.showHeader ? root.headerHeight + 6 : 6) + root.padding
                anchors.leftMargin: 6 + root.padding
                anchors.rightMargin: 6 + root.padding
                anchors.bottomMargin: 6 + root.padding
            }
        }
    }
}
