pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/base"
import "../ds/composites"
import "../ds/primitives"
import "../services"
import "../strings"

// spec 021, front D (contracts/catalogo.md, FR-051, FR-071, R10): SYSTEM › Top bar › City. A small window over the page,
// like the 020's dialogs: a text field (typed with the keys, silent: no sound per key, FR-071), Enter searches the
// Open-Meteo geocoding (nothing is searched while typing), and up to 10 results (name, region, country) in the 020's
// LiveList, with the loading ring while it searches; ↓↑ move into the results, Enter picks one (Weather.chooseCity:
// the city is saved and Location becomes City) and the window closes. Esc (and ← in the field) hand the key back to
// SettingsPage, which closes the pane.
// SettingsPage owns the hook (front 0): it creates this object, passes it every key while `active` and shows its
// dumpState() in `settings dump`. The window itself is drawn into `host` (the page) when SettingsPage sets it; with
// no host the pane still works from the keys, it just isn't seen (frente-d-pedidos.md asks the junction for the line).
QtObject {
    id: root

    property bool active: false                  // the pane is open on the page
    property var host: null                      // the Item the window is drawn into (SettingsPage)
    property real s: host?.s ?? 1
    signal closeRequested()

    property string query: ""
    property string searchedFor: ""              // what the last Enter searched, in this opening
    readonly property var results: searchedFor !== "" ? Weather.results : []
    readonly property bool searching: Weather.searching
    property int current: -1                     // -1 = the field; 0… = a result

    readonly property string message: searching ? Strings.weather.searching
        : searchedFor !== "" && results.length === 0 ? (Weather.lastError || Strings.weather.noResults)
        : Weather.lastError
    readonly property var rows: results.map((r, i) => ({ id: String(i), label: String(r.name ?? ""),
                                                         text: [r.region, r.country].filter(x => x).join(" · ") }))

    onActiveChanged: {
        query = "";
        searchedFor = "";
        current = -1;
    }
    onResultsChanged: if (current >= results.length) current = results.length - 1

    function search(): void {
        const q = query.trim();
        if (q === "")
            return;
        searchedFor = q;
        current = -1;
        Weather.search(q);
    }
    function choose(i: int): void {
        if (i < 0 || i >= results.length)
            return;
        if (Weather.chooseCity(i) === "ok") {
            Sounds.play("confirm");
            closeRequested();
        }
    }

    // true when the pane used the key; false gives Esc and ← back to SettingsPage (it closes the pane)
    function handleKey(event: var): bool {
        const k = event.key;
        if (k === Qt.Key_Escape)
            return false;
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (current >= 0)
                choose(current);
            else
                search();
            return true;
        }
        if (k === Qt.Key_Down) {
            if (results.length > 0) {
                current = Math.min(current + 1, results.length - 1);
                Sounds.play("move");
            }
            return true;
        }
        if (k === Qt.Key_Up) {
            if (current >= 0) {
                current--;
                Sounds.play("move");
            }
            return true;
        }
        if (k === Qt.Key_Left) {
            if (current >= 0) {
                current = -1;
                return true;
            }
            return false;
        }
        if (k === Qt.Key_Backspace) {
            query = query.slice(0, -1);
            current = -1;
            return true;
        }
        const t = String(event.text ?? "");
        if (t !== "" && t.charCodeAt(0) >= 32 && query.length < 80) {
            query += t;
            current = -1;
        }
        return true;                             // every other key stays here while the pane is open
    }
    function dumpState(): var {
        const l = view?.list ?? null;
        const top = l ? l.list.topRow : 0, vis = l ? l.list.visibleRows : 0;
        return {
            query: query, searchedFor: searchedFor, results: results.map(r => Weather.placeName(r)), searching: searching,
            current: current, message: message, drawn: view !== null,
            list: { count: results.length, first: results.length ? top : -1,
                    last: results.length ? Math.min(results.length, top + Math.max(1, vis)) - 1 : -1,
                    overflows: l ? l.list.overflows : false, cut: false, cutBottom: false }
        };
    }

    // --- the window ----------------------------------------------------------------------------------------
    property var view: null
    readonly property bool wanted: active && host !== null
    onWantedChanged: {
        if (wanted && !view)
            view = windowComponent.createObject(host);
        else if (!wanted && view) {
            view.destroy();
            view = null;
        }
    }
    property Component windowComponent: Component {
        Item {
            id: win
            readonly property alias list: results
            Connections {
                target: root
                function onRowsChanged(): void {
                    Qt.callLater(() => {
                        results.rows = root.rows;
                        results.list.sync();
                    });
                }
            }
            anchors.fill: parent
            z: 50
            function u(v: real): int {
                return Tokens.px(v, root.s);
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 1 - Tokens.motion.dialogTo)
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: root.closeRequested()
            }
            Item {
                id: box
                width: win.u(Tokens.space.confirmW)
                height: hints.y + hints.height + win.u(24)
                x: Math.round((win.width - width) / 2)
                y: Math.round((win.height - height) / 2)

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }
                Card {
                    id: card
                    anchors.fill: parent
                    s: root.s
                    mark: true
                    title: String(SettingsModel.find("topbar", "city")?.label ?? "")
                }
                Label {
                    id: hint
                    x: card.margin
                    y: card.headerH + win.u(22)
                    width: parent.width - 2 * card.margin
                    s: root.s
                    role: "standard"
                    font.weight: Font.Medium
                    font.variableAxes: ({ "wght": Font.Medium })
                    wrapMode: Text.Wrap
                    text: Strings.settings.topbar.cityHint
                }
                // the field: the typed text and a caret square, on the paper plate of the 020's dialog
                Rectangle {
                    id: field
                    x: card.margin
                    y: hint.y + hint.implicitHeight + win.u(18)
                    width: parent.width - 2 * card.margin
                    height: win.u(56)
                    color: Tokens.color.darkYellow
                    border.width: Tokens.line(root.current < 0 ? 2 : Tokens.space.rule, root.s)
                    border.color: Tokens.color.darkGray
                    clip: true

                    Row {
                        x: win.u(16)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: win.u(4)
                        Label {
                            id: typed
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, field.width - win.u(48))
                            elide: Text.ElideLeft
                            s: root.s
                            role: "standard"
                            text: root.query
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: win.u(10)
                            height: win.u(22)
                            color: Tokens.color.darkGray
                            visible: root.current < 0
                        }
                    }
                }
                LiveList {
                    id: results
                    x: card.margin - selectorRoom
                    y: field.y + field.height + win.u(16)
                    width: parent.width - 2 * card.margin + selectorRoom
                    height: fitHeight(win.u(5 * 66 + 40))
                    s: root.s
                    caption: root.searchedFor
                    setKey: "city"
                    // handed over a turn later, then the rows synced by hand: bound directly, the inner OptionList's
                    // onOptionsChanged ran late (only on the next read) and no row was made; frente-d-pedidos.md 7
                    rows: []
                    Component.onCompleted: rows = root.rows
                    busy: root.searching
                    emptyText: root.searchedFor !== "" || root.message !== "" ? root.message : ""
                    currentIndex: root.current
                    focused: root.current >= 0
                    onCursorRequested: index => root.current = index
                    onActivated: index => root.choose(index)
                }
                Rectangle {
                    id: rule
                    x: card.margin
                    y: results.y + results.height + win.u(18)
                    width: parent.width - 2 * card.margin
                    height: Tokens.line(Tokens.space.rule, root.s)
                    color: Tokens.color.lightGray
                }
                KeyHints {
                    id: hints
                    anchors.right: parent.right
                    anchors.rightMargin: card.margin
                    y: rule.y + rule.height + win.u(16)
                    s: root.s
                    model: root.current >= 0 ? [
                        { key: Strings.settings.keyUpDown, label: Strings.settings.select },
                        { key: Strings.settings.keyEnter, label: Strings.settings.choose },
                        { key: Strings.settings.keyEsc, label: Strings.settings.close }
                    ] : [
                        { key: Strings.settings.keyEnter, label: Strings.settings.topbar.search ?? Strings.weather.searching.replace("…", "") },
                        { key: Strings.settings.keyEsc, label: Strings.settings.close }
                    ]
                }
            }
        }
    }
}
