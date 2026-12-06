import QtQuick
import "../../services"
import "../../strings"

// spec 021, front C owns this file (FR-036 to FR-040): TRAY, the drawer's apps as a list (when the bar has no room for
// the drawer), each with its place. FRONT 0 SKELETON: the band, the rows for the dump and the footer.
PopupContent {
    title: Strings.popup.tray
    summary: String(Tray.drawer.length)
    rows: Tray.items.filter(i => i.place === "drawer").map(i => ({ id: i.id, label: i.title, value: "", dimmed: false, reason: "" }))
    footer: ({ label: Strings.popup.footerKey.arg("Top bar"), category: "topbar", row: "tray-apps" })
}
