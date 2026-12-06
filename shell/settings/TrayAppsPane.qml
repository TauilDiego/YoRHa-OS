import QtQuick
import "../services"
import "../strings"

// spec 021, front C owns this file (contracts/catalogo.md, FR-038): SYSTEM › Top bar › Tray apps, one row per app
// the tray has seen (running or not), each Pinned / Drawer / Hidden, written to Tray.setPlace.
// FRONT 0 SKELETON: the interface SettingsPage calls; it draws nothing and hands every key back.
QtObject {
    id: root

    property bool active: false                  // the pane is open on the page
    signal closeRequested()

    readonly property var rows: Tray.items.map(i => ({ id: i.id, label: i.title, text: Strings.tray.places[i.place] ?? "" }))
    property int current: 0

    // true when the pane used the key; false gives Esc and ← back to SettingsPage (it closes the pane)
    function handleKey(event: var): bool {
        return false;
    }
    function dumpState(): var {
        return { rows: rows, current: current };
    }
}
