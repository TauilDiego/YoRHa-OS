import QtQuick
import "../services"
import "../strings"

// spec 021, front D owns this file (contracts/catalogo.md, FR-051): SYSTEM › Top bar › City, a text field and up to
// 10 results from Weather.search; Enter on a result calls Weather.chooseCity.
// FRONT 0 SKELETON: the interface SettingsPage calls; it draws nothing and hands every key back.
QtObject {
    id: root

    property bool active: false                  // the pane is open on the page
    signal closeRequested()

    property string query: ""
    readonly property var results: Weather.results
    readonly property bool searching: Weather.searching
    property int current: 0

    // true when the pane used the key; false gives Esc and ← back to SettingsPage (it closes the pane)
    function handleKey(event: var): bool {
        return false;
    }
    function dumpState(): var {
        return { query: query, results: results.map(r => String(r?.name ?? "")), searching: searching, current: current };
    }
}
