#!/usr/bin/env python3
"""Adds the NieR glitch to your own copy of the Omarchy menu.

The menu (Super + Space, Super + K and the rest) then opens out of a line with
a glitch and pixel-dissolves when dismissed, and marks the selected row as the
NieR MENU does (a bar wiping in from the left, a shadow, a diamond beside it),
while a theme with [nier] enabled = "on" is current. It is also drawn as a
stack of tabs: every row a bordered card with a hard shadow and
a bar down its right side, inverted when selected, lettered in condensed
capitals ([nier] menu-look = "off" keeps Omarchy's own look). Under any other
theme it behaves as before.

It edits the Menu.qml of the plugin cloned from omarchy.menu (made with
`omarchy plugin clone omarchy.menu`) and copies the shader beside it. The
original is kept as Menu.qml.pre-nier.

    patch-menu.py            apply, or apply again after this tool has changed
    patch-menu.py --undo     put the original Menu.qml back

After an Omarchy update that changes the menu, clone the menu again and run
this again. If the new menu no longer has the lines this looks for, it says
which and changes nothing.
"""
import json
import pathlib
import shutil
import sys

MARK = "// nier-fx"
HERE = pathlib.Path(__file__).resolve().parent
SHADER = HERE.parent / "plugins" / "nier.core" / "hub" / "nierfx.frag.qsb"
PLUGINS = pathlib.Path.home() / ".config" / "omarchy" / "plugins"

ROOT_PROPS = '''  // nier-fx: glitch open and dissolve close under a NieR theme. Added by
  // nier-omarchy/tools/patch-menu.py; every addition carries this tag.
  readonly property bool nierFx: Commons.Color.shellValues["nier.enabled"] === "on"
    && Commons.Color.shellValues["nier.menu-fx"] !== "off" && !Style.reduceMotion
  // nier-fx: keeps the window up after `opened` goes false, while the card dissolves.
  property bool nierHold: false
  // nier-fx: set by the ways of closing that must clear the screen at once.
  property bool nierSkipClose: false
  // nier-fx: the selected row is drawn as in the NieR MENU: a bar that wipes
  // in from the left over a shadow, with a diamond pointing at it.
  readonly property bool nierSelect: Commons.Color.shellValues["nier.enabled"] === "on"
    && Commons.Color.shellValues["nier.menu-fx"] !== "off"
  // nier-fx: the card and its rows are drawn as tabs:
  // bordered cards with a hard shadow and a bar down the right side.
  readonly property bool nierLook: nierSelect && Commons.Color.shellValues["nier.menu-look"] !== "off"
  readonly property string nierFont: nierLook && Qt.fontFamilies().indexOf("IBM Plex Sans Condensed") !== -1
    ? "IBM Plex Sans Condensed" : fontFamily
  readonly property string nierMono: nierLook && Qt.fontFamilies().indexOf("IBM Plex Mono") !== -1
    ? "IBM Plex Mono" : fontFamily
'''

ROW_FIND = ('''              color: row.hasCursor ? root.selectedBackground : "transparent"
              borderSpec: row.hasCursor ? root.selectedBorderSpec : Border.none()
''')

ROW = '''              color: row.hasCursor && !root.nierSelect ? root.selectedBackground : "transparent"  // nier-fx
              borderSpec: row.hasCursor && !root.nierSelect ? root.selectedBorderSpec : Border.none()  // nier-fx

              // nier-fx: tells the diamond which row to sit beside.
              readonly property bool nierMarked: row.hasCursor && root.nierSelect
              onNierMarkedChanged: nierPointer.note(row, nierMarked)
              Component.onCompleted: nierPointer.note(row, nierMarked)
              Component.onDestruction: nierPointer.note(row, false)

              // nier-fx: as a tab the row keeps its right and bottom edge free
              // for its shadow.
              readonly property int nierInset: root.nierLook ? 4 : 0

              // nier-fx: the shadow, the tab itself, the bar wiping in from
              // the left, and the bar down the right side.
              Rectangle {
                visible: root.nierSelect
                x: root.nierLook ? row.nierInset : 3
                y: x
                width: parent.width - row.nierInset
                height: parent.height - row.nierInset
                color: root.nierLook ? Qt.darker(root.background, 2.0) : root.selectedBackground
                opacity: root.nierLook ? 0.45 : (row.hasCursor ? 0.18 : 0)
                Behavior on opacity { NumberAnimation { duration: 160 } }
              }
              Rectangle {
                visible: root.nierLook
                width: parent.width - row.nierInset
                height: parent.height - row.nierInset
                color: Commons.Color.background
                border.color: root.foreground
                border.width: 1
              }
              Rectangle {
                visible: root.nierSelect
                property real fill: row.hasCursor ? 1 : 0
                width: (parent.width - row.nierInset) * fill
                height: parent.height - row.nierInset
                color: root.selectedBackground
                Behavior on fill {
                  enabled: !Style.reduceMotion
                  NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }
              }
              Rectangle {
                visible: root.nierLook
                x: parent.width - row.nierInset - width
                width: 6
                height: parent.height - row.nierInset
                color: row.hasCursor ? root.selectedText : root.foreground
              }
'''

LIST_FIND = '''          ListView {
            id: resultList
'''

POINTER = '''          // nier-fx: a diamond in the card's margin, bobbing beside the selected row.
          Item {
            id: nierPointer
            // The selected row, which reports itself as it gains and loses the cursor.
            property Item target: null
            function note(item, marked) {
              if (marked) target = item
              else if (target === item) target = null
            }
            property real bob: 0
            visible: !!target
            z: 1
            width: 8
            height: 8
            x: -12 + bob
            y: target ? target.y - resultList.contentY + (target.height - (root.nierLook ? 4 : 0) - height) / 2 : 0
            SequentialAnimation on bob {
              loops: Animation.Infinite
              running: nierPointer.visible && !Style.reduceMotion
              NumberAnimation { to: -1.5; duration: 450; easing.type: Easing.InOutSine }
              NumberAnimation { to: 0; duration: 450; easing.type: Easing.InOutSine }
            }
            Rectangle {
              anchors.fill: parent
              rotation: 45
              color: root.selectedBackground
            }
          }

'''

PANEL = '''    // nier-fx: the window stays for the dissolve, without holding the keyboard.
    shown: (root.opened && root.rowsLoaded) || root.nierHold
    shownKeyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "omarchy-menu"

    // nier-fx: how far each part of the effect has run.
    property real nierGlitch: 0
    property real nierDissolve: 0
    property real nierUnfold: 1
    property real nierTime: 0
    readonly property bool nierBusy: nierOpenAnim.running || nierCloseAnim.running

    function nierRelease() {
      nierCloseAnim.stop()
      nierGlitch = 0
      nierDissolve = 0
      nierUnfold = 1
      root.nierHold = false
    }

    // nier-fx: the card unfolds from a line with a glitch once it is on screen.
    onContentRevealedChanged: {
      if (!contentRevealed || !root.opened) return
      nierCloseAnim.stop()
      nierDissolve = 0
      root.nierSkipClose = false
      if (!root.nierFx) return
      root.nierHold = true
      nierOpenAnim.restart()
    }

    Connections {
      target: root
      function onOpenedChanged() {
        if (!root.nierHold) return
        if (root.opened) {
          // Opened again before the dissolve finished.
          nierCloseAnim.stop()
          panel.nierDissolve = 0
          panel.nierGlitch = 0
        } else if (root.nierSkipClose || !root.nierFx) {
          panel.nierRelease()
        } else {
          nierOpenAnim.stop()
          panel.nierUnfold = 1
          nierCloseAnim.restart()
        }
      }
    }

    ParallelAnimation {
      id: nierOpenAnim
      NumberAnimation { target: panel; property: "nierUnfold"; from: 0.02; to: 1; duration: 240; easing.type: Easing.OutExpo }
      NumberAnimation { target: panel; property: "nierGlitch"; from: 1; to: 0; duration: 400; easing.type: Easing.OutQuad }
    }
    SequentialAnimation {
      id: nierCloseAnim
      ParallelAnimation {
        SequentialAnimation {
          NumberAnimation { target: panel; property: "nierGlitch"; to: 0.8; duration: 80 }
          NumberAnimation { target: panel; property: "nierGlitch"; to: 0.2; duration: 220 }
        }
        NumberAnimation { target: panel; property: "nierDissolve"; from: 0; to: 1; duration: 300; easing.type: Easing.InQuad }
      }
      ScriptAction { script: panel.nierRelease() }
    }
    NumberAnimation on nierTime {
      from: 0
      to: 1000
      duration: 1000000
      loops: Animation.Infinite
      running: panel.nierBusy
    }
    // nier-fx: never leave the window up if the dissolve is somehow cut short.
    Timer {
      interval: 900
      running: root.nierHold && !root.opened
      onTriggered: panel.nierRelease()
    }
'''

CARD = '''      padding: root.contentMargin

      // nier-fx: the card unfolds from its middle line and is drawn through the glitch shader.
      transform: Scale { origin.y: card.height / 2; yScale: panel.nierUnfold }
      layer.enabled: panel.nierGlitch > 0.001 || panel.nierDissolve > 0.001
      layer.effect: ShaderEffect {
        property real time: panel.nierTime
        property real glitch: panel.nierGlitch
        property real dissolve: panel.nierDissolve
        property real cellSize: 10
        property size resolution: Qt.size(card.width, card.height)
        property color inkColor: Commons.Color.foreground
        fragmentShader: Qt.resolvedUrl("nierfx.frag.qsb")
      }

      // nier-fx: the bar down the card's right side.
      Rectangle {
        visible: root.nierLook
        anchors.right: parent.right
        width: 6
        height: parent.height
        color: root.foreground
      }
'''

CARD_FIND = '    BorderSurface {\n      id: card\n'

CARD_SHADOW = '''    // nier-fx: the card's hard shadow, once it has unfolded.
    Rectangle {
      visible: root.nierLook && panel.nierUnfold >= 1
      x: card.x + 6
      y: card.y + 6
      width: card.width
      height: card.height
      color: Qt.darker(root.background, 2.0)
      opacity: 0.5 * (1 - panel.nierDissolve)
    }

'''

LABEL_FIND = '''                  color: row.hasCursor ? root.selectedText : root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.heading
                  font.weight: Font.Medium
'''

LABEL = '''                  color: row.hasCursor ? root.selectedText : root.foreground
                  font.family: root.nierFont  // nier-fx
                  font.capitalization: root.nierLook ? Font.AllUppercase : Font.MixedCase  // nier-fx
                  font.letterSpacing: root.nierLook ? 2.5 : 0  // nier-fx
                  font.pixelSize: Style.font.heading
                  font.weight: Font.Medium
'''

DETAIL_FIND = '''                  color: root.foreground
                  opacity: root.isSnapshotRow(row.itemId) ? 0.85 : 0.52
                  font.family: root.fontFamily
'''

DETAIL = '''                  color: row.hasCursor && root.nierLook ? root.selectedText : root.foreground  // nier-fx
                  opacity: root.isSnapshotRow(row.itemId) ? 0.85 : (root.nierLook ? 0.7 : 0.52)  // nier-fx
                  font.family: root.nierMono  // nier-fx
                  font.letterSpacing: root.nierLook ? 1 : 0  // nier-fx
'''

INPUT_FIND = '''            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            onTextChanged: if (text !== root.filterText) root.setFilter(text)
'''

INPUT = '''            font.family: root.nierFont  // nier-fx
            font.letterSpacing: root.nierLook ? 2.5 : 0  // nier-fx
            font.pixelSize: Style.font.heading
            onTextChanged: if (text !== root.filterText) root.setFilter(text)
'''

PROMPT_FIND = '''            opacity: 0.58
            font.family: root.fontFamily
'''

PROMPT = '''            opacity: 0.58
            font.family: root.nierFont  // nier-fx
            font.capitalization: root.nierLook ? Font.AllUppercase : Font.MixedCase  // nier-fx
            font.letterSpacing: root.nierLook ? 4 : 0  // nier-fx
'''

# (what to find, what to put in its place); each must occur exactly once.
EDITS = [
    ('  property bool opened: false\n',
     '  property bool opened: false\n' + ROOT_PROPS),
    # A choice made for a script that is waiting: clear the screen at once.
    ('    applySerial = requestSerial\n    opened = false\n    filterText = ""\n    root.finishRequest(value)\n',
     '    applySerial = requestSerial\n    root.nierSkipClose = true  // nier-fx\n    opened = false\n    filterText = ""\n    root.finishRequest(value)\n'),
    # An action: dissolve, unless it is one that looks at or leaves the screen.
    ('    applySerial = requestSerial\n    opened = false\n    filterText = ""\n    root.runAction(action)\n',
     '    applySerial = requestSerial\n'
     '    root.nierSkipClose = /screenshot|screenrecord|capture|picker|ocr|lock|suspend|logout|reboot|shutdown/i.test(JSON.stringify(action) || "")  // nier-fx\n'
     '    opened = false\n    filterText = ""\n    root.runAction(action)\n'),
    ('    if (root.dmenuActive) root.finishRequest(null)\n    opened = false\n',
     '    root.nierSkipClose = root.dmenuActive  // nier-fx\n    if (root.dmenuActive) root.finishRequest(null)\n    opened = false\n'),
    ('    shown: root.opened && root.rowsLoaded\n    WlrLayershell.namespace: "omarchy-menu"\n', PANEL),
    ('    Rectangle {\n      anchors.fill: parent\n      color: root.scrim\n    }\n',
     '    Rectangle {\n      anchors.fill: parent\n      color: root.scrim\n      opacity: 1 - panel.nierDissolve  // nier-fx\n    }\n'),
    # The unfold scales the card, which the menu takes for the pointer moving
    # and so selects the row under it. Rows ignore the pointer until it ends.
    ('    if (!pointerGate.moved(item, mouse)) return\n',
     '    if (panel.nierUnfold < 1) return  // nier-fx\n    if (!pointerGate.moved(item, mouse)) return\n'),
    (ROW_FIND, ROW),
    (LIST_FIND, POINTER + LIST_FIND),
    ('      id: card\n', None),  # only checked: the card the effect is attached to
    (CARD_FIND, CARD_SHADOW + CARD_FIND),
    # As tabs the rows stand further apart, with room on the right for the bar.
    ('  property int rowSpacing: Style.spacing.xs\n',
     '  property int rowSpacing: root.nierLook ? Style.space(6) : Style.spacing.xs  // nier-fx\n'),
    ('  readonly property real rowReservedBorderRight: Border.right(selectedBorderSpec)\n',
     '  readonly property real rowReservedBorderRight: Border.right(selectedBorderSpec) + (nierLook ? 10 : 0)  // nier-fx\n'),
    ('Style.space(520) : Style.space(300))',
     'Style.space(root.nierLook ? 560 : 520) : Style.space(root.nierLook ? 340 : 300))'),
    ('                id: contentColumn\n',
     '                id: contentColumn\n                anchors.verticalCenterOffset: -row.nierInset / 2  // nier-fx\n'),
    ('                id: uninstallButton\n',
     '                id: uninstallButton\n                anchors.verticalCenterOffset: -row.nierInset / 2  // nier-fx\n'),
    (LABEL_FIND, LABEL),
    (DETAIL_FIND, DETAIL),
    (INPUT_FIND, INPUT),
    (PROMPT_FIND, PROMPT),
    ('      padding: root.contentMargin\n', CARD),
]


def find_clone():
    for manifest in sorted(PLUGINS.glob("*/manifest.json")):
        try:
            data = json.loads(manifest.read_text())
        except (OSError, ValueError):
            continue
        if (data.get("omarchy") or {}).get("clonedFrom") == "omarchy.menu":
            return manifest.parent
    return None


def main():
    undo = "--undo" in sys.argv[1:]
    plugin = find_clone()
    if not plugin:
        sys.exit("patch-menu: no plugin cloned from omarchy.menu in " + str(PLUGINS)
                 + "\nMake one with: omarchy plugin clone omarchy.menu")
    menu = plugin / "Menu.qml"
    backup = plugin / "Menu.qml.pre-nier"

    if undo:
        if not backup.exists():
            sys.exit("patch-menu: no " + backup.name + " to put back")
        shutil.copy2(backup, menu)
        backup.unlink()
        (plugin / "nierfx.frag.qsb").unlink(missing_ok=True)
        print("Restored " + str(menu))
        return

    text = menu.read_text()
    again = MARK in text
    if again:
        # Patched by an earlier run: start again from the original it kept.
        if not backup.exists():
            sys.exit("patch-menu: " + str(menu) + " is already patched and " + backup.name
                     + " is gone; clone the menu again")
        text = backup.read_text()
    missing = [find for find, _ in EDITS if text.count(find) != 1]
    if missing:
        sys.exit("patch-menu: " + str(menu) + " has changed; these lines were not found exactly once:\n"
                 + "\n".join("  " + repr(m) for m in missing) + "\nNothing was changed.")
    if not SHADER.exists():
        sys.exit("patch-menu: the shader " + str(SHADER) + " is missing")
    for find, replace in EDITS:
        if replace is not None:
            text = text.replace(find, replace)
    if not again:
        shutil.copy2(menu, backup)
    shutil.copy2(SHADER, plugin / "nierfx.frag.qsb")
    menu.write_text(text)
    print("Patched " + str(menu) + " (original kept as " + backup.name + ")")


if __name__ == "__main__":
    main()
