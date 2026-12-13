import QtQuick
import qs.Commons as Commons

// The Omarchy menu (Super + Space) as a tab of the MENU: its rows on the
// left, the selected row's icon and details on the right. Typing searches,
// Enter opens a submenu or runs a row, Backspace and Esc go back.
Item {
    id: root
    property bool revealed: false
    signal requestClose

    property string activeMenu: "root"
    property var navStack: []
    property string filter: ""
    property var rows: []
    // Rows left out of the lists here, as the MENU has tabs of its own for
    // them. Search still finds what is inside them.
    readonly property var hidden: ({
            "system": true
        })

    readonly property var cur: rows[list.currentIndex] ?? null
    readonly property var curEntry: cur ? (MenuData.items[cur.itemId] ?? null) : null
    readonly property var curAlt: curEntry && MenuData.ready ? MenuData.lib.altVariant(MenuData.items, MenuData.whenResults, MenuData.disabledResults, curEntry) : null
    readonly property string trail: {
        const path = MenuData.ready && activeMenu !== "root" ? MenuData.lib.pathFor(MenuData.items, activeMenu) : "";
        return "ROOT" + (path ? " // " + path.split(" › ").join(" // ").toUpperCase() : "");
    }

    Component.onCompleted: {
        MenuData.evaluateGuards();
        rebuild(true);
    }
    Connections {
        target: MenuData
        function onRevisionChanged() {
            root.rebuild(false);
        }
        function onReadyChanged() {
            root.rebuild(true);
        }
    }

    function firstSelectable(from, dir) {
        for (let i = from; i >= 0 && i < rows.length; i += dir)
            if (!rows[i].disabled)
                return i;
        return -1;
    }

    // `reset` puts the cursor back on the first row; otherwise it stays on
    // the row it was on, if that row is still listed.
    function rebuild(reset) {
        const d = MenuData;
        if (!d.ready) {
            rows = [];
            return;
        }
        if (!d.items[activeMenu]) {
            activeMenu = "root";
            navStack = [];
        }
        const active = activeMenu;
        const lib = d.lib;
        const q = filter.trim();
        const keep = !reset && cur ? cur.itemId : "";
        let out = [];
        try {
            if (q) {
                const here = [], below = [];
                for (const id of d.itemOrder) {
                    const entry = d.items[id];
                    if (!entry || id === "root" || hidden[id] || !lib.isDescendantOf(d.items, id, active))
                        continue;
                    const usable = lib.isVisible(d.items, d.itemOrder, d.whenResults, entry) && !lib.isDisabled(d.disabledResults, entry);
                    if (!lib.matchesQuery(entry, q, usable))
                        continue;
                    const row = lib.displayRow(d.items, d.itemOrder, d.checkedResults, d.disabledResults, entry, lib.parentPathFor(d.items, id), lib.searchScore(d.items, entry, q));
                    (entry.parent === active ? here : below).push(row);
                }
                const byScore = (a, b) => a.score !== b.score ? a.score - b.score : a.path.localeCompare(b.path);
                out = here.sort(byScore).concat(below.sort(byScore));
            } else {
                // A row that stands in for another while Alt is held is not
                // listed beside it.
                const alts = lib.altVariantIds(d.items, d.itemOrder);
                for (const id of d.itemOrder) {
                    const entry = d.items[id];
                    if (!entry || entry.parent !== active || alts[id] || hidden[id] || !lib.isVisible(d.items, d.itemOrder, d.whenResults, entry))
                        continue;
                    out.push(lib.displayRow(d.items, d.itemOrder, d.checkedResults, d.disabledResults, entry, entry.description, entry.order));
                }
            }
        } catch (e) {
            console.warn("nier: the Omarchy menu's rows could not be listed:", e);
            out = [];
        }
        for (const row of out) {
            const entry = d.items[row.itemId];
            if (entry && entry.current)
                row.label += " ✓";
        }
        rows = out;
        let at = keep ? out.findIndex(r => r.itemId === keep) : -1;
        if (at < 0)
            at = firstSelectable(0, 1);
        list.currentIndex = Math.max(0, at);
    }

    function setFilter(text) {
        filter = text;
        if (text.trim())
            MenuData.loadProvidersUnder(activeMenu);
        rebuild(true);
    }
    function enter(id) {
        if (id === activeMenu)
            return;
        navStack = navStack.concat([activeMenu]);
        activeMenu = id;
        filter = "";
        rebuild(true);
        MenuData.loadProvider(id, true);
    }
    function back() {
        if (activeMenu === "root")
            return false;
        let to = "root";
        if (navStack.length > 0) {
            to = navStack[navStack.length - 1];
            navStack = navStack.slice(0, -1);
        } else {
            const entry = MenuData.items[activeMenu];
            if (entry && entry.parent)
                to = entry.parent;
        }
        const from = activeMenu;
        activeMenu = to;
        filter = "";
        rebuild(true);
        // Back on the row that was left.
        const at = rows.findIndex(r => r.target === from || r.itemId === from);
        if (at >= 0)
            list.currentIndex = at;
        return true;
    }
    function move(delta) {
        const at = firstSelectable(list.currentIndex + delta, delta > 0 ? 1 : -1);
        if (at >= 0)
            list.currentIndex = at;
    }
    function run(action) {
        root.requestClose();
        if (action)
            Commons.Util.execDetached(action);
    }
    function activate(index, alt) {
        const row = rows[index];
        if (!row || row.disabled)
            return;
        if (row.kind === "menu" || row.kind === "link") {
            const target = row.target || row.itemId;
            const entry = MenuData.items[target];
            // A list this tab cannot make is the Omarchy menu's to show.
            if (entry && entry.provider && !MenuData.providers[entry.provider])
                run("omarchy-shell shell summon omarchy.menu " + Commons.Util.shellQuote(JSON.stringify({
                    menu: target
                })));
            else
                enter(target);
            return;
        }
        const variant = alt ? MenuData.lib.altVariant(MenuData.items, MenuData.whenResults, MenuData.disabledResults, MenuData.items[row.itemId]) : null;
        run(variant ? variant.action : row.action);
    }

    // Left, right and Tab are the menu's, for changing tabs.
    function handleKey(e) {
        const k = e.key;
        const ctrl = e.modifiers & Qt.ControlModifier;
        if (k === Qt.Key_Down || (k === Qt.Key_J && ctrl)) {
            move(1);
        } else if (k === Qt.Key_Up || (k === Qt.Key_K && ctrl)) {
            move(-1);
        } else if (k === Qt.Key_PageDown) {
            const at = firstSelectable(Math.min(rows.length - 1, list.currentIndex + 8), -1);
            if (at >= 0)
                list.currentIndex = at;
        } else if (k === Qt.Key_PageUp) {
            const at = firstSelectable(Math.max(0, list.currentIndex - 8), 1);
            if (at >= 0)
                list.currentIndex = at;
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (list.currentItem && cur && !cur.disabled)
                list.currentItem.fire(!!(e.modifiers & Qt.AltModifier));
        } else if (k === Qt.Key_Escape) {
            if (filter !== "")
                setFilter("");
            else
                return back();
        } else if (k === Qt.Key_Backspace) {
            if (filter !== "")
                setFilter(ctrl ? "" : filter.slice(0, -1));
            else
                back();
        } else if (e.text.length === 1 && e.text >= " " && e.text !== "\x7f" && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            // With nothing typed yet the digits are still the tabs', the
            // brackets too, and a space confirms as it does elsewhere.
            if (filter === "") {
                if ((e.text >= "0" && e.text <= "9") || e.text === "[" || e.text === "]")
                    return false;
                if (e.text === " ") {
                    if (list.currentItem && cur && !cur.disabled)
                        list.currentItem.fire(false);
                    return true;
                }
            }
            setFilter(filter + e.text);
        } else {
            return false;
        }
        return true;
    }

    // ── Left: search + rows ──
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
            Text {
                id: typed
                anchors.left: prompt.right
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - x - 24)
                elide: Text.ElideLeft
                text: root.filter
                textFormat: Text.PlainText
                color: Theme.ink
                font.family: Theme.mono
                font.pixelSize: Theme.row
            }
            // Block caret
            Rectangle {
                anchors.left: typed.right
                anchors.leftMargin: 1
                anchors.verticalCenter: parent.verticalCenter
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
        }

        // Where in the menu this is, and the way back.
        Item {
            id: crumb
            x: 30
            anchors.top: searchBox.bottom
            anchors.topMargin: 10
            width: parent.width - 30
            height: 18
            opacity: root.revealed ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 300
                }
            }
            Text {
                id: backText
                visible: root.activeMenu !== "root"
                anchors.verticalCenter: parent.verticalCenter
                text: "◀ BACK"
                color: Theme.ink
                opacity: backMouse.containsMouse ? 1 : 0.7
                font.family: Theme.font
                font.pixelSize: Theme.caption
                font.letterSpacing: Theme.spacing
                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.back()
                }
            }
            Text {
                anchors.left: backText.visible ? backText.right : parent.left
                anchors.leftMargin: backText.visible ? 14 : 0
                anchors.right: count.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideLeft
                text: root.trail
                color: Theme.ink
                opacity: 0.7
                font.family: Theme.mono
                font.pixelSize: Theme.caption
            }
            Text {
                id: count
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.rows.length.toString().padStart(2, "0") + " ENTRIES"
                color: Theme.ink
                opacity: 0.7
                font.family: Theme.mono
                font.pixelSize: Theme.caption
            }
        }

        ListView {
            id: list
            anchors.top: crumb.bottom
            anchors.topMargin: 10
            anchors.bottom: parent.bottom
            width: parent.width
            leftMargin: 30
            clip: true
            spacing: 6
            model: root.rows
            currentIndex: 0
            boundsBehavior: Flickable.StopAtBounds
            highlight: Item {}
            highlightMoveDuration: 120
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 60
            preferredHighlightEnd: height - 60

            delegate: SelectRow {
                id: rowItem
                required property var modelData
                required property int index
                readonly property bool opens: modelData.kind === "menu" || modelData.kind === "link"
                property bool alt: false
                function fire(withAlt) {
                    alt = withAlt;
                    trigger();
                }
                width: list.width - 30
                height: 38
                enabled: !modelData.disabled
                opacity: modelData.disabled ? 0.4 : 1
                label: modelData.label.toUpperCase()
                hint: opens ? (modelData.childCount > 0 ? modelData.childCount.toString().padStart(2, "0") + " ▸" : "▸") : ""
                selected: ListView.isCurrentItem && !modelData.disabled
                revealed: root.revealed
                revealDelay: root.filter !== "" ? 0 : Math.min(index, 12) * 28
                onEntered: list.currentIndex = index
                onActivated: {
                    const withAlt = alt;
                    alt = false;
                    root.activate(index, withAlt);
                }
            }

            Text {
                anchors.centerIn: parent
                visible: list.count === 0 && root.revealed
                text: !MenuData.ready ? (MenuData.broken ? "MENU DATA UNAVAILABLE" : "READING MENU DATA") : root.filter !== "" ? "NO MATCHING DATA" : "NO ENTRIES"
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

            // The row's glyph in a bracketed frame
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
                Text {
                    id: glyph
                    anchors.centerIn: parent
                    text: root.cur ? (root.cur.icon || "■") : ""
                    textFormat: Text.PlainText
                    color: Theme.ink
                    font.family: root.cur && root.cur.iconFont ? root.cur.iconFont : Commons.Style.font.menuFamily
                    font.pixelSize: 56
                    opacity: root.revealed ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 300
                        }
                    }
                }
                // Scan line sweeping over the glyph on selection change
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
                        target: glyph
                        property: "scale"
                        from: 0.85
                        to: 1
                        duration: 260
                        easing.type: Easing.OutBack
                    }
                }
                Connections {
                    target: root
                    function onCurChanged() {
                        if (root.revealed)
                            scanAnim.restart();
                    }
                }
            }

            YText {
                width: parent.width
                elide: Text.ElideRight
                fullText: root.cur ? root.cur.label.toUpperCase() : "—"
                revealed: root.revealed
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
                fullText: {
                    if (!root.cur)
                        return "";
                    if (root.curEntry && root.curEntry.description)
                        return root.curEntry.description;
                    if (root.cur.disabled)
                        return "Already installed.";
                    if (root.cur.kind === "action")
                        return "Runs this command and closes the menu.";
                    return "Opens " + root.cur.path + ".";
                }
                revealed: root.revealed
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
                model: {
                    const c = root.cur;
                    if (!c)
                        return [];
                    const opens = c.kind === "menu" || c.kind === "link";
                    const out = [["TYPE", opens ? "SUBMENU" : "ACTION"], ["PATH", c.path.split(" › ").join(" / ").toUpperCase()], ["ID", c.itemId]];
                    if (opens && c.childCount > 0)
                        out.push(["ENTRIES", c.childCount.toString().padStart(2, "0")]);
                    if (!opens && c.action)
                        out.push(["COMMAND", c.action]);
                    if (root.curAlt)
                        out.push(["ALT + ENTER", root.curAlt.label.toUpperCase()]);
                    return out;
                }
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
                        width: Math.min(implicitWidth, parent.width - 120)
                        elide: Text.ElideRight
                        text: meta.modelData[1]
                        textFormat: Text.PlainText
                        color: Theme.ink
                        font.family: Theme.mono
                        font.pixelSize: Theme.caption
                    }
                }
            }
        }
    }
}
