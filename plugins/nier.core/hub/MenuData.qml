pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons

// The Omarchy menu's rows (Super + Space), for the MENU's OMARCHY tab. It
// reads the same two files the Omarchy menu does (the shipped definition and
// ~/.config/omarchy/extensions/omarchy-menu.jsonc) and puts them together
// with Omarchy's own MenuModel.js, so that a row added, hidden or retitled
// there is the same here. It lives for as long as the shell does: the tab
// opens on the answers it already has and asks again in the background.
Item {
    id: root

    readonly property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"
    readonly property string home: Quickshell.env("HOME")
    readonly property string languagePath: Quickshell.env("OMARCHY_LANGUAGE_FILE") || ((Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/omarchy/language")

    // MenuModel.js, behind an object made at run time: a JavaScript import
    // has to be written out as a literal path, and Omarchy's is only known
    // once the shell is up.
    property var lib: null
    property bool broken: false
    readonly property bool ready: lib !== null && !broken && itemOrder.length > 1

    property string defaultRaw: ""
    property string userRaw: ""
    property bool defaultSettled: false
    property bool userSettled: false
    property var defaultItems: []
    property var userItems: []
    property string language: "en"
    property var catalog: ({})

    property var items: ({})
    property var itemOrder: []
    property var whenResults: ({})
    property var checkedResults: ({})
    property var disabledResults: ({})
    property bool guardsPending: false
    // Goes up whenever the rows or what is known about them change.
    property int revision: 0

    // Touching the singleton is what starts it.
    function warm() {
    }

    Component.onCompleted: {
        const names = ["keepMenuRows", "applyTranslations", "mergeMenuSources", "swapProviderRows", "guardScript", "isVisible", "isDisabled", "altVariant", "altVariantIds", "isDescendantOf", "pathFor", "parentPathFor", "matchesQuery", "searchScore", "displayRow", "slugify", "snapshotTitleParts"];
        let src = 'import QtQml\nimport "file://' + omarchyPath + '/shell/plugins/menu/MenuModel.js" as M\nQtObject {\n';
        for (const n of names)
            src += "    function " + n + "(a, b, c, d, e, f, g, h) { return M." + n + "(a, b, c, d, e, f, g, h) }\n";
        src += "}\n";
        try {
            lib = Qt.createQmlObject(src, root, "NierMenuModel.qml");
        } catch (e) {
            console.warn("nier: the Omarchy menu model could not be loaded:", e);
            broken = true;
        }
        rebuild(false);
    }

    function rebuild(skipGuards) {
        if (!lib || broken)
            return;
        try {
            defaultItems = lib.keepMenuRows(defaultItems, defaultRaw, true);
            userItems = lib.keepMenuRows(userItems, userRaw, false);
            const merged = lib.mergeMenuSources(lib.applyTranslations(defaultItems, catalog), userItems, catalog.root && catalog.root.label);
            providerRevision++;
            providersLoaded = ({});
            providerQueue = [];
            items = merged.items;
            itemOrder = merged.itemOrder;
        } catch (e) {
            console.warn("nier: the Omarchy menu could not be read:", e);
            broken = true;
            return;
        }
        revision++;
        if (!skipGuards && defaultSettled && userSettled)
            evaluateGuards();
    }

    FileView {
        path: root.omarchyPath + "/default/omarchy/omarchy-menu.jsonc"
        watchChanges: true
        printErrors: false
        onLoaded: {
            root.defaultRaw = text();
            root.defaultSettled = true;
            root.rebuild(false);
        }
        onLoadFailed: {
            root.defaultSettled = true;
            root.rebuild(false);
        }
        onFileChanged: reload()
    }
    FileView {
        path: root.home + "/.config/omarchy/extensions/omarchy-menu.jsonc"
        watchChanges: true
        printErrors: false
        onLoaded: {
            root.userRaw = text();
            root.userSettled = true;
            root.rebuild(false);
        }
        onLoadFailed: {
            root.userRaw = "";
            root.userSettled = true;
            root.rebuild(false);
        }
        onFileChanged: reload()
    }

    // The language, and its titles for the shipped rows.
    FileView {
        path: root.languagePath
        watchChanges: true
        printErrors: false
        onLoaded: root.setLanguage(text())
        onLoadFailed: root.setLanguage("")
        onFileChanged: reload()
    }
    FileView {
        id: catalogFile
        path: root.omarchyPath + "/default/i18n/" + root.language + "/menu.json"
        watchChanges: true
        printErrors: false
        onLoaded: {
            let parsed = ({});
            try {
                parsed = JSON.parse(text() || "{}");
            } catch (e) {}
            root.catalog = parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : ({});
            root.rebuild(true);
        }
        onLoadFailed: {
            root.catalog = ({});
            root.rebuild(true);
        }
        onFileChanged: reload()
    }
    function setLanguage(raw) {
        let code = String(raw || "").trim();
        if (!/^[a-z]{2,3}(-[A-Za-z]{2})?$/.test(code))
            code = "en";
        if (language !== code)
            language = code;
    }

    // ── when / checked / disabled ──
    // Every condition in the menu, answered by one bash run. The rows show on
    // the last answers until the new ones are in.
    function evaluateGuards() {
        if (!lib || broken)
            return;
        if (guardProc.running) {
            guardsPending = true;
            return;
        }
        guardsPending = false;
        let script = "";
        try {
            script = lib.guardScript(items);
        } catch (e) {
            console.warn("nier: the Omarchy menu's conditions could not be read:", e);
        }
        if (!script) {
            whenResults = ({});
            checkedResults = ({});
            disabledResults = ({});
            revision++;
            return;
        }
        guardProc.collected = "";
        guardProc.command = ["bash", "-lc", script];
        guardProc.running = true;
    }
    Process {
        id: guardProc
        property string collected: ""
        stdout: SplitParser {
            onRead: data => guardProc.collected += data + "\n"
        }
        onExited: (exitCode, exitStatus) => {
            // A run that was cut short only knows about the rows it reached.
            if (exitCode === 0 && exitStatus === 0) {
                const w = {}, c = {}, d = {};
                for (const raw of guardProc.collected.split("\n")) {
                    const line = raw.trim();
                    const colon = line.lastIndexOf(":");
                    if (colon < 0)
                        continue;
                    const rest = line.substring(0, colon);
                    const tagAt = rest.lastIndexOf(":");
                    if (tagAt < 0)
                        continue;
                    const value = line.substring(colon + 1) === "1";
                    const id = rest.substring(0, tagAt);
                    const tag = rest.substring(tagAt + 1);
                    if (tag === "w")
                        w[id] = value;
                    else if (tag === "c")
                        c[id] = value;
                    else if (tag === "d")
                        d[id] = value;
                }
                root.whenResults = w;
                root.checkedResults = c;
                root.disabledResults = d;
                root.revision++;
            }
            if (root.guardsPending)
                Qt.callLater(root.evaluateGuards);
        }
    }

    // ── Lists made at run time ──
    // The submenus Omarchy fills from a command (fonts, kernels and so on),
    // as its Menu.qml does: one row per line of `label\tvalue\tcurrent`. A
    // submenu naming a list that is not here is handed to the Omarchy menu.
    readonly property var providers: ({
            "fonts": {
                script: "current=$(omarchy-font-current 2>/dev/null); omarchy-font-list 2>/dev/null | while read -r f; do [[ -z $f ]] && continue; printf '%s\\t%s\\t%s\\n' \"$f\" \"$f\" \"$current\"; done",
                icon: "",
                volatile: true,
                actionFor: value => "omarchy-font-set " + Commons.Util.shellQuote(value)
            },
            "power-profiles": {
                script: "current=$(powerprofilesctl get 2>/dev/null); omarchy-powerprofiles-list 2>/dev/null | while read -r p; do [[ -z $p ]] && continue; printf '%s\\t%s\\t%s\\n' \"$p\" \"$p\" \"$current\"; done",
                icon: "󰐋",
                volatile: true,
                labelFor: value => value.replace(/-/g, " "),
                actionFor: value => "omarchy-powerprofiles-set autodetect " + Commons.Util.shellQuote(value)
            },
            "kernels": {
                script: "current=$(omarchy-kernel get 2>/dev/null); omarchy-kernel list 2>/dev/null | while read -r k; do [[ -z $k ]] && continue; printf '%s\\t%s\\t%s\\n' \"$k\" \"$k\" \"$current\"; done",
                icon: "",
                volatile: true,
                actionFor: value => "omarchy-kernel set " + Commons.Util.shellQuote(value)
            },
            "snapshots": {
                script: "[[ $(omarchy-boot-backend) == systemd-boot ]] || exit 0; omarchy-snapshot list 2>/dev/null | while IFS=$'\\t' read -r n title; do [[ -z $n ]] && continue; printf '%s\\t%s\\t\\n' \"$title\" \"$n\"; done",
                icon: "󰁯",
                volatile: true,
                actionFor: value => "omarchy-launch-floating-terminal-with-presentation omarchy-snapshot boot " + Commons.Util.shellQuote(value)
            },
            "languages": {
                script: "current=$(omarchy-language 2>/dev/null); omarchy-language list 2>/dev/null | while IFS=$'\\t' read -r name code english; do [[ -z $code ]] && continue; printf '%s\\t%s\\t%s\\t%s\\n' \"$name\" \"$code\" \"$current\" \"$english\"; done",
                icon: "",
                volatile: true,
                actionFor: value => "omarchy-language " + Commons.Util.shellQuote(value)
            }
        })
    property var providersLoaded: ({})
    property var providerQueue: []
    property int providerRevision: 0

    function markProvider(id, loaded) {
        const next = Object.assign({}, providersLoaded);
        next[id] = loaded;
        providersLoaded = next;
    }
    // `fresh` runs the command again for a list that may have changed since.
    function loadProvider(id, fresh) {
        const entry = items[id];
        const spec = entry && entry.provider ? providers[entry.provider] : null;
        if (!spec)
            return;
        if (fresh && spec.volatile && providersLoaded[id])
            markProvider(id, false);
        if (providersLoaded[id])
            return;
        if (providerQueue.indexOf(id) < 0)
            providerQueue = providerQueue.concat([id]);
        startNextProvider();
    }
    // For a search, which looks inside every list below `active`.
    function loadProvidersUnder(active) {
        if (!ready)
            return;
        for (const id of itemOrder) {
            const entry = items[id];
            if (!entry || !entry.provider || !providers[entry.provider] || providersLoaded[id])
                continue;
            if (active !== "root" && id !== active && !lib.isDescendantOf(items, id, active))
                continue;
            if (!lib.isVisible(items, itemOrder, whenResults, entry))
                continue;
            loadProvider(id, false);
        }
    }
    function startNextProvider() {
        if (providerProc.running)
            return;
        while (providerQueue.length > 0) {
            const id = providerQueue[0];
            providerQueue = providerQueue.slice(1);
            const entry = items[id];
            const spec = entry && entry.provider ? providers[entry.provider] : null;
            if (!spec || providersLoaded[id])
                continue;
            markProvider(id, true);
            providerProc.menuId = id;
            providerProc.providerKey = entry.provider;
            providerProc.revision = providerRevision;
            providerProc.collected = "";
            providerProc.command = ["bash", "-lc", spec.script];
            providerProc.running = true;
            return;
        }
    }
    function mergeProviderRows(raw, menuId, key) {
        const spec = providers[key];
        if (!spec || !lib)
            return;
        const rows = [];
        const taken = {};
        for (const l of String(raw || "").split("\n")) {
            if (!l.trim())
                continue;
            const parts = l.split("\t");
            const rawLabel = (parts[0] || "").trim();
            const title = key === "snapshots" ? lib.snapshotTitleParts(rawLabel) : [rawLabel, ""];
            const label = spec.labelFor ? spec.labelFor(title[0]) : title[0];
            const value = (parts[1] || parts[0] || "").trim();
            const current = (parts[2] || "").trim();
            if (!label)
                continue;
            let rowId = menuId + "." + lib.slugify(value);
            while (taken[rowId])
                rowId += "-";
            taken[rowId] = true;
            rows.push({
                id: rowId,
                parent: menuId,
                kind: "action",
                icon: spec.icon || "",
                current: value === current,
                label: label,
                title: "",
                target: "",
                description: title[1],
                action: spec.actionFor(value),
                provider: "",
                aliases: [],
                searchTerms: (parts[3] ? [parts[3].trim()] : []).concat(label !== rawLabel ? [rawLabel] : []),
                when: "",
                checked: "",
                disabled: "",
                order: 0
            });
        }
        const merged = lib.swapProviderRows(items, itemOrder, menuId, rows);
        items = merged.items;
        itemOrder = merged.itemOrder;
        revision++;
    }
    Process {
        id: providerProc
        property string menuId: ""
        property string providerKey: ""
        property string collected: ""
        property int revision: 0
        stdout: SplitParser {
            onRead: data => providerProc.collected += data + "\n"
        }
        onExited: {
            if (providerProc.revision === root.providerRevision)
                root.mergeProviderRows(providerProc.collected, providerProc.menuId, providerProc.providerKey);
            root.startNextProvider();
        }
    }
}
