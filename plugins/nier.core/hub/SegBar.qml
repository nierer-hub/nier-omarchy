import QtQuick

// Segmented gauge; segments light up one after another.
Row {
    id: root
    property real value: 0
    property int segments: 20
    property real segWidth: 8
    property real segHeight: 14
    property color color: Theme.ink
    property bool revealed: true
    readonly property int lit: revealed ? Math.round(Math.max(0, Math.min(1, value)) * segments) : 0
    spacing: 3

    Repeater {
        model: root.segments
        Rectangle {
            required property int index
            readonly property bool on: index < root.lit
            width: root.segWidth
            height: root.segHeight
            color: on ? root.color : "transparent"
            border.color: root.color
            border.width: 1
            opacity: on ? 1 : 0.35
            Behavior on color {
                SequentialAnimation {
                    PauseAnimation {
                        duration: index * 12
                    }
                    ColorAnimation {
                        duration: 90
                    }
                }
            }
        }
    }
}
