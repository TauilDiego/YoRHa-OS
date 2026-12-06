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
        maxBody: Math.max(Tokens.px(120, root.s), root.maxBody - 2 * root.padY)     // the card's ceiling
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
