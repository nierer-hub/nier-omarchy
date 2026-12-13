import QtQuick

// Terminal-style text reveal: characters type in from the left while the next
// few cycle through random glyphs, then settle. Optional blinking caret.
Text {
    id: root
    property string fullText: ""
    property bool revealed: true
    property int stepMs: 18
    property int delay: 0
    property bool caret: false
    property string glyphs: "#%&*+-/<=>?@[]^_{}|~0123456789ABCDEFGHJKLMNPQRSTUVWXYZ"

    property int _settled: 0
    property bool _caretOn: true
    readonly property bool running: delayTimer.running || stepTimer.running

    font.family: Theme.font
    font.letterSpacing: Theme.spacing
    color: Theme.ink
    textFormat: Text.PlainText

    function restart() {
        stepTimer.stop();
        _settled = 0;
        if (!revealed) {
            delayTimer.stop();
            text = "";
            return;
        }
        render();
        if (delay > 0)
            delayTimer.restart();
        else
            stepTimer.restart();
    }

    function render() {
        if (!revealed) {
            text = "";
            return;
        }
        const n = fullText.length;
        let s = fullText.substring(0, _settled);
        const tail = Math.min(n - _settled, 4);
        for (let i = 0; i < tail; i++) {
            const ch = fullText[_settled + i];
            s += (ch === " " || ch === "\n") ? ch : glyphs[Math.floor(Math.random() * glyphs.length)];
        }
        if (caret && _settled >= n)
            s += _caretOn ? "_" : " ";
        text = s;
    }

    onFullTextChanged: restart()
    onRevealedChanged: restart()
    Component.onCompleted: restart()

    Timer {
        id: delayTimer
        interval: Math.max(1, root.delay)
        onTriggered: stepTimer.restart()
    }
    Timer {
        id: stepTimer
        interval: root.stepMs
        repeat: true
        onTriggered: {
            root._settled += Math.max(1, Math.ceil(root.fullText.length / 22));
            if (root._settled >= root.fullText.length) {
                root._settled = root.fullText.length;
                stop();
            }
            root.render();
        }
    }
    Timer {
        interval: 530
        repeat: true
        running: root.caret && root.revealed
        onTriggered: {
            root._caretOn = !root._caretOn;
            if (!stepTimer.running)
                root.render();
        }
    }
}
