import QtQuick
import "../ds"

// spec 021 (FR-013, FR-020): the trigger's plate and stem, as the pause menu's selected tab reaches its rule. The plate
// is an ink strip under the trigger, just under the bar's bottom edge; the stem drops from it to the card's top. `progress`
// 0 → 1 draws them in (the card runs it: Tokens.motion.popupStemIn down, popupStemOut back up). Every edge sits on the
// screen's physical pixels (`dpr`). Lives in the popup layer's window, which begins at the bar's bottom edge (the
// card's clicks never reach it: the stem is under the card's top).
Item {
    id: root

    property real s: 1
    property real dpr: 1
    property real topY: 0                         // the bar's bottom edge (logical px)
    property real bottomY: 0                      // the card's top edge
    property real cx: 0                          // the trigger's center
    property real plateW: 0                      // the trigger's width (0 = no plate: a card opened without a trigger)
    property real progress: 0
    property color ink: Tokens.color.darkGray

    readonly property real lineW: Tokens.vline(Tokens.line(2, s), dpr)
    readonly property real plateH: Tokens.vline(Tokens.line(4, s), dpr)

    visible: progress > 0

    Rectangle {
        id: plate
        visible: root.plateW > 0
        readonly property real full: Tokens.snap(root.plateW + 2 * Tokens.px(6, root.s), root.dpr)
        width: Tokens.snap(full * Math.min(1, root.progress * 2), root.dpr)
        height: root.plateH
        x: Tokens.snap(root.cx - width / 2, root.dpr)
        y: Tokens.snap(root.topY, root.dpr)          // under the bar's edge: the layer's window begins there
        color: root.ink
    }
    Rectangle {
        width: root.lineW
        x: Tokens.snap(root.cx - width / 2, root.dpr)
        y: Tokens.snap(root.topY, root.dpr)
        height: Tokens.snap(Math.max(0, root.bottomY - root.topY) * Math.max(0, Math.min(1, root.progress)), root.dpr)
        color: root.ink
    }
}
