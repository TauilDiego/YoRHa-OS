pragma ComponentBehavior: Bound

import QtQuick
import "../popup/contents"
import "../services"
import "../strings"

// spec 021, front C (contracts/catalogo.md, FR-038, R10): SYSTEM › Top bar › Tray apps, one row per app the tray knows
// (running, and the hidden ones kept in tray.json), each Pinned / Drawer / Hidden, written to Tray.setPlace: the same
// rows as the TRAY card. While open it takes the keys: ↑↓ move, ←→ change the place, Enter activates the app; Esc and ←
// at the first place are handed back (SettingsPage closes the pane).
// SettingsPage puts `view` (TrayAppRows, in step with this object's cursor) under the page's rows while it is open.
QtObject {
    id: root

    property bool active: false                  // the pane is open on the page
    signal closeRequested()

    readonly property var places: ["pinned", "drawer", "hidden"]
    readonly property var rows: Tray.items.map(i => ({ id: i.id, label: i.title, text: Strings.tray.places[i.place] ?? "", live: i.live }))
    property int current: 0
    onRowsChanged: if (current >= rows.length) current = Math.max(0, rows.length - 1)
    onActiveChanged: if (active) current = 0

    function step(dir: int): bool {
        const a = Tray.items[current];
        if (!a)
            return false;
        const at = places.indexOf(a.place);
        const next = at + dir;
        if (next < 0 || next >= places.length)
            return dir > 0;                      // ← past Pinned is handed back (closes the pane)
        Tray.setPlace(a.id, places[next]);
        return true;
    }
    // true when the pane used the key; false gives Esc and ← back to SettingsPage (it closes the pane)
    function handleKey(event: var): bool {
        const k = event.key;
        const n = rows.length;
        if (k === Qt.Key_Escape)
            return false;
        if (n === 0)
            return k !== Qt.Key_Left;
        if (k === Qt.Key_Up || k === Qt.Key_Down) {
            current = ((current + (k === Qt.Key_Up ? -1 : 1)) % n + n) % n;
            return true;
        }
        if (k === Qt.Key_Left || k === Qt.Key_Right)
            return step(k === Qt.Key_Left ? -1 : 1);
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            const a = Tray.items[current];
            if (a && a.live)
                Tray.activate(a.id);
            return true;
        }
        return false;
    }
    function dumpState(): var {
        return { rows: rows, current: current, empty: rows.length === 0 ? Strings.settings.topbar.trayAppsNone : "" };
    }

    // The list to draw under SYSTEM › Top bar's rows while the pane is open (the junction places it).
    readonly property Component view: Component {
        TrayAppRows {
            id: rowsView
            focused: root.active
            onCursorChanged: root.current = cursor
            // the keys move the pane's cursor; the pointer and the wheel move the rows' (a Binding: both stay in step)
            Binding {
                target: rowsView
                property: "cursor"
                value: root.current
            }
        }
    }
}
