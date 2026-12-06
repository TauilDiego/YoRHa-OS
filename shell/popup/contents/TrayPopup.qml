import QtQuick
import "../../ds"
import "../../ds/primitives"
import "../../services"
import "../../strings"

// spec 021, front C (FR-038, US3.4, US3.6, US3.7, SC-008): TRAY, opened by a click (left or right) on the drawer's
// arrow: every app the tray knows (running, and the hidden ones kept in tray.json), each with ◂ Pinned / Drawer /
// Hidden ▸; changing the value changes the bar at once. Enter activates the app; a right click on the row (or
// Shift+Enter / Menu) opens its menu, glued to the row. The same rows as SYSTEM › Top bar › Tray apps (TrayAppRows).
PopupContent {
    id: root

    title: Strings.popup.tray
    summary: String(Tray.items.filter(i => i.live).length)
    footer: ({ label: Strings.popup.footerKey.arg("Top bar"), category: "topbar", row: "tray-apps" })

    readonly property int padY: Tokens.px(12, s)
    // The body's ceiling: under the bar, the band and the footer, down to the screen's bottom margin (the card does not
    // hand it down yet: frente-c-pedidos.md).
    property real maxBody: Math.max(Tokens.px(120, s), (Window.height > 0 ? Window.height : 768) - Settings.barHeight
                                    - 2 * Tokens.px(Tokens.space.popupMargin, s) - Tokens.px(Tokens.space.popupGapBelow, s)
                                    - Tokens.px(40 + 36, s) - 2 * padY)

    rows: list_.dumpRows()
    list: ({ items: list_.count, count: list_.count, first: list_.first, last: list_.last, cut: false, cutBottom: false, busy: false,
             cursor: list_.cursor })
    implicitHeight: Tray.items.length > 0 ? list_.implicitHeight + 2 * padY : emptyLabel.implicitHeight + 2 * padY

    function keys(event: var): bool {
        return list_.handleKey(event);
    }

    TrayAppRows {
        id: list_
        y: root.padY
        width: root.width
        visible: count > 0
        s: root.s
        maxBody: root.maxBody
        onMenuRequested: (id, row) => {
            const p = row.mapToItem(null, 0, 0);
            Popups.open("traymenu", "tray:" + id, Popups.screen, { x: Math.round(p.x), w: Math.round(row.width) }, Popups.byKeyboard);
        }
    }
    Label {
        id: emptyLabel
        x: Tokens.px(Tokens.space.selectorW + Tokens.space.selectorGap + 16, root.s)
        y: root.padY
        visible: Tray.items.length === 0
        s: root.s
        role: "listButton"
        text: Strings.tray.empty
        color: Tokens.color.mediumGray
    }
    function rowBox(i: int): var {
        return list_.rowBox(i);
    }
}
