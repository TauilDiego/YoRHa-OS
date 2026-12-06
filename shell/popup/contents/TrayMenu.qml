import QtQuick
import "../../services"
import "../../strings"

// spec 021, front C owns this file (FR-032, FR-033, R4): the app's own menu (QsMenuOpener over Tray.item(id).menu, or
// Tray.menuOf(id) under a fixture), no band, "No answer from the app." after 150 ms without children (G1: probe T3).
// FRONT 0 SKELETON: no band, the menu's state for the dump.
PopupContent {
    readonly property string itemId: Popups.menuItem
    title: ""
    menu: ({ state: Tray.fixture ? "ready" : "waiting", depth: 1 })
    rows: Tray.menuOf(itemId).map((m, i) => ({ id: String(m?.id ?? i), label: String(m?.text ?? ""), value: "", dimmed: m?.enabled === false, reason: "" }))
}
