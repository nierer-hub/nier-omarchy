import QtQuick

// NieR menu row: ink bar wipes in from the left and inverts the text,
// a bobbing diamond cursor points at the active row, clicks flash.
Item {
    id: root
    property string label: ""
    property string hint: ""
    property bool selected: false
    property bool showCursor: true
    property bool revealed: true
    property int revealDelay: 0
    property int fontSize: Theme.row
    property color accent: Theme.ink
    // Lit by the pointer only while the pointer is in use (see Theme).
    readonly property bool hovered: mouse.containsMouse && Theme.pointerLive
    readonly property bool active: selected || hovered

    signal activated
    signal entered

    implicitWidth: 280
    implicitHeight: 38

    property real fill: active ? 1 : 0
    Behavior on fill {
        NumberAnimation {
            duration: Theme.fast
            easing.type: Easing.OutCubic
        }
    }

    // Reveal: slide in from the left with a fade.
    property bool _shown: false
    opacity: _shown ? 1 : 0
    transform: Translate {
        x: root._shown ? 0 : -24
        Behavior on x {
            NumberAnimation {
                duration: Theme.normal
                easing.type: Easing.OutCubic
            }
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.normal
        }
    }
    onRevealedChanged: {
        Theme.pointerRest();
        revealTimer.restart();
    }
    Component.onCompleted: revealTimer.restart()
    Timer {
        id: revealTimer
        interval: Math.max(1, root.revealDelay)
        onTriggered: root._shown = root.revealed
    }

    // Cursor
    Item {
        id: cursor
        width: 18
        height: 14
        x: -30 + bob
        anchors.verticalCenter: parent.verticalCenter
        opacity: root.active && root.showCursor ? 1 : 0
        visible: opacity > 0
        property real bob: 0
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.fast
            }
        }
        SequentialAnimation on bob {
            loops: Animation.Infinite
            running: cursor.visible
            NumberAnimation {
                to: -5
                duration: 450
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                to: 0
                duration: 450
                easing.type: Easing.InOutSine
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 10
            rotation: 45
            color: root.accent
        }
        Rectangle {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -9
            width: 8
            height: 2
            color: root.accent
        }
    }

    // Shadow + base
    Rectangle {
        x: 3
        y: 3
        width: parent.width
        height: parent.height
        color: Theme.ink
        opacity: root.active ? 0.18 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.fast
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.paperDark
        opacity: 0.6
    }
    Rectangle {
        id: capSq
        x: 12
        width: 9
        height: 9
        anchors.verticalCenter: parent.verticalCenter
        color: root.accent
    }
    Text {
        id: base
        x: 34
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - hintText.implicitWidth - 24
        elide: Text.ElideRight
        text: root.label
        color: root.accent
        font.family: Theme.font
        font.pixelSize: root.fontSize
        font.weight: Font.Medium
        font.letterSpacing: Theme.spacing
    }
    Text {
        id: hintText
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.hint
        color: root.accent
        opacity: 0.7
        font.family: Theme.mono
        font.pixelSize: Theme.label
    }

    // Ink fill and inverted copy, clipped to the fill width.
    Rectangle {
        id: inkFill
        width: parent.width * root.fill
        height: parent.height
        color: root.accent
    }
    Item {
        width: inkFill.width
        height: parent.height
        clip: true
        Rectangle {
            x: capSq.x
            width: capSq.width
            height: capSq.height
            y: capSq.y
            color: Theme.paper
        }
        Text {
            x: base.x
            width: base.width
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: Theme.paper
            font: base.font
        }
        Text {
            x: hintText.x
            anchors.verticalCenter: parent.verticalCenter
            text: root.hint
            color: Theme.paper
            opacity: 0.8
            font: hintText.font
        }
    }

    Rectangle {
        id: flash
        anchors.fill: parent
        color: Theme.paperLight
        opacity: 0
    }
    NumberAnimation {
        id: flashAnim
        target: flash
        property: "opacity"
        from: 0.95
        to: 0
        duration: 300
        easing.type: Easing.OutQuad
    }

    function trigger() {
        flashAnim.restart();
        root.activated();
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Where the pointer is on the screen, so that a row moving under a
        // still pointer is not taken for the pointer moving.
        function track(x, y) {
            const p = mouse.mapToItem(null, x, y);
            const was = Theme.pointerLive;
            Theme.pointerAt(p.x, p.y);
            return !was && Theme.pointerLive;
        }
        onEntered: {
            track(mouseX, mouseY);
            if (Theme.pointerLive)
                root.entered();
        }
        onPositionChanged: m => {
            if (track(m.x, m.y))
                root.entered();
        }
        onClicked: root.trigger()
    }
}
