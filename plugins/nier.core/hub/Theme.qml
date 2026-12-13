pragma Singleton
import QtQuick
import qs.Commons as Commons

// The menu's palette and type, taken from the current Omarchy theme. The
// names come from the game's light menu: "paper" is what a panel is made of
// and "ink" is what is drawn on it. In a dark theme the paper is dark and the
// ink pale.
Item {
    // ── Palette ──
    readonly property color paper: Commons.Color.background
    // The flash on a chosen row, and the resting colour of a row.
    readonly property color paperLight: Commons.Color.foreground
    readonly property color paperDark: Qt.lighter(paper, 1.5)
    readonly property color ink: Commons.Color.foreground
    readonly property color inkDark: Qt.darker(paper, 2.0)
    readonly property color alert: Commons.Color.accent

    // ── Pointer or keys ──
    // A row under the pointer is only lit while the pointer is what the user
    // is steering with. It stops counting when a key is pressed and when a
    // menu opens under it, and counts again once it really moves; rows that
    // slide or scroll beneath a still pointer do not wake it.
    property bool pointerLive: false
    property real pointerX: -1
    property real pointerY: -1
    function pointerAt(x, y) {
        if (pointerX >= 0 && (Math.abs(x - pointerX) > 1 || Math.abs(y - pointerY) > 1))
            pointerLive = true;
        pointerX = x;
        pointerY = y;
    }
    function keyUsed() {
        pointerLive = false;
    }
    function pointerRest() {
        pointerLive = false;
        pointerX = -1;
        pointerY = -1;
    }

    // ── Type ──
    // The first family that is installed. The condensed face is the bar's too
    // (shared/NierLabel.qml), so the bar and the menu read as one.
    function pick(wanted, fallback) {
        const have = Qt.fontFamilies();
        for (let i = 0; i < wanted.length; i++)
            if (have.indexOf(wanted[i]) !== -1)
                return wanted[i];
        return fallback;
    }
    readonly property string font: pick(["IBM Plex Sans Condensed", "TeX Gyre Heros Cn"], "Noto Sans")
    readonly property string mono: pick(["IBM Plex Mono"], "Noto Sans Mono")

    // Sizes, in pixels. Nothing is set smaller than micro.
    readonly property int micro: 10
    readonly property int caption: 11
    readonly property int label: 12
    readonly property int body: 14
    readonly property int row: 16
    readonly property int title: 18
    readonly property int heading: 24
    readonly property int display: 30
    readonly property int hero: 120

    // Letter spacing: tight for data, spacing for running labels, wide for
    // headings, widest for the few large titles.
    readonly property real tight: 1
    readonly property real spacing: 2.5
    readonly property real wide: 4
    readonly property real widest: 8

    // ── Motion ──
    readonly property int fast: 160
    readonly property int normal: 280
    readonly property int slow: 480
}
