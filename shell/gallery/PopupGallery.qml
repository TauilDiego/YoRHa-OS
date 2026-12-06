pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../popup"

// spec 021, front B (T084): the bar's popup card in each phase, held still (BarPopupCard.freeze), on a full-screen page
// of paper: the stem dropping, the grid, the triangles, the assembly, open, the swap (content out, frame sliding, new
// content in) and the closing; then UPDATE open. Opened over IPC (`popupfx gallery`), Esc closes it. Not in the main
// gallery's Tab cycle yet: adding a page there changes the checks that count Tab presses (004, 007), which the junction
// adjusts together (frente-b-pedidos.md).
PanelWindow {
    id: root

    signal closeRequested()

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Tokens.color.darkYellow
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "yorha-popup-gallery"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property real s: height / 1080
    readonly property var scr: screen          // typed QuickshellScreenInfo: through a `var` for its name
    readonly property real dpr: Tokens.scaleOf(scr?.name ?? "")
    readonly property real cardS: s * 0.5
    readonly property int cols: 4
    readonly property real cellW: Math.floor((width - 2 * Tokens.px(60, s)) / cols)
    readonly property real cellH: Math.floor((height - Tokens.px(200, s)) / 2)

    // [caption, kind, mode, ms]: the open's marks follow BarPopupCard (stem 160, grid ×pace, triangles ×pace)
    readonly property var stills: [
        ["1 · stem", "date", "open", 90],
        ["2 · grid", "date", "open", 185],
        ["3 · triangles", "date", "open", 290],
        ["4 · assembly", "date", "open", 470],
        ["5 · open", "date", "idle", 0],
        ["6 · swap: out", "date", "swap", 70],
        ["7 · swap: slide", "update", "swap", 270],
        ["8 · closing", "date", "close", 110]
    ]

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.closeRequested()

        PageHeader {
            x: Tokens.px(Tokens.space.pageMarginH, root.s)
            y: Tokens.px(40, root.s)
            s: root.s
            title: "POPUP"
            // with Reduce motion (or a fixture) every phase lasts 0 ms: there is nothing between closed and open to hold
            subtitle: Tokens.instant ? "-the bar's card (Reduce motion: no phases)" : "-the bar's card, phase by phase"
        }

        Grid {
            x: Tokens.px(60, root.s)
            y: Tokens.px(180, root.s)
            columns: root.cols

            Repeater {
                model: root.stills
                Item {
                    id: cell
                    required property var modelData
                    width: root.cellW
                    height: root.cellH
                    clip: true

                    Label {
                        x: Tokens.px(10, root.s)
                        s: root.s
                        role: "small"
                        color: Tokens.color.darkGray
                        text: cell.modelData[0]
                    }
                    // the bar's strip, a stand-in
                    Rectangle {
                        y: Tokens.px(30, root.s)
                        width: parent.width
                        height: Tokens.hair(1, root.dpr)
                        color: Tokens.color.darkGray
                    }
                    BarPopupCard {
                        id: card
                        anchors.fill: parent
                        s: root.cardS
                        dpr: root.dpr
                        barHeight: Tokens.px(30, root.s)
                        here: true
                        fixedKind: cell.modelData[1]
                        fixedAnchor: ({ x: Math.round(cell.width / 2 - Tokens.px(40, root.s)), w: Tokens.px(50, root.s) })
                        Component.onCompleted: Qt.callLater(() => card.freeze(cell.modelData[2], cell.modelData[3]))
                    }
                }
            }
        }
    }
}
