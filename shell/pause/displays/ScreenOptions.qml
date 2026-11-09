pragma ComponentBehavior: Bound

import QtQuick
import "../../ds"
import "../../ds/base"
import "../../ds/primitives"
import "../../ds/composites"

// The options of one screen (spec 018, FR-005 to FR-013, FR-040), in the list's place: a card with
// "1  eDP-1" and the model in its header, a note under it when the screen has its own line in the
// person's config (CONFIG, FR-040) or a twin (FR-044), and the rows: Screen, Resolution, Refresh
// rate, Scale, Orientation, Mirror, Main screen, then the ALL SCREENS group (Identify screens, Apply,
// Undo changes, Forget this arrangement). The rows are spec 003's OptionRows at the wallpaper
// picker's smaller text (pickerOptionScale), each value ◂ ▸ from what the screen lists; a dimmed row
// keeps the cursor and says why in the footer (the page's).
// The column fits the card and scrolls by whole rows (the group's title takes a row's place), also on
// the wheel; a cursor left out of view comes back to the nearest row in view (cursorRequested).
//   entries: [{ id, label, type: "choice"|"action", values, index, dimmed } | { group }]
//   currentIndex counts the rows (not the title).
Item {
    id: root

    property real s: 1
    property real dpr: 1
    property string title: ""
    property string subtitle: ""
    property string note: ""
    property string description: ""              // the current row's (or why it is dimmed, in alert)
    property bool descriptionAlert: false
    property var entries: []
    property int currentIndex: 0
    property bool focused: true

    signal stepped(int index, int dir)
    signal activated(int index)
    signal hoveredIndex(int index)
    signal cursorRequested(int index)

    function u(v: real): int {
        return Tokens.px(v, s);
    }

    // rows (selectable) ↔ entries
    readonly property var rowEntry: {
        const out = [];
        entries.forEach((e, i) => {
            if (e.group === undefined)
                out.push(i);
        });
        return out;
    }
    readonly property int count: rowEntry.length

    readonly property int rowH: u(Tokens.space.listItemH)
    readonly property int pitch: rowH + u(Tokens.space.listItemGap)
    readonly property int railRoom: u(Tokens.space.railGap) + Tokens.line(Tokens.space.rail, s)
    readonly property int selectorRoom: u(Tokens.space.selectorW + Tokens.space.selectorGap)

    // --- whole-row scrolling (the OptionList's rule) ------------------------------------------------
    readonly property int visibleRows: Math.max(1, Math.floor((window.height - 2 * railRoom + pitch - rowH) / pitch))
    property int topRow: 0
    readonly property int maxTop: Math.max(0, entries.length - visibleRows)
    readonly property real scrollY: Math.min(topRow, maxTop) * pitch
    readonly property bool overflows: entries.length > visibleRows
    function follow(): void {
        const e = rowEntry[currentIndex] ?? 0;
        let first = Math.min(topRow, maxTop);
        // the group's title comes into view with its first row
        const top = e > 0 && entries[e - 1]?.group !== undefined ? e - 1 : e;
        if (top < first)
            first = top;
        else if (e >= first + visibleRows)
            first = e - visibleRows + 1;
        topRow = Math.max(0, Math.min(first, maxTop));
    }
    onCurrentIndexChanged: follow()
    onEntriesChanged: Qt.callLater(follow)
    onVisibleRowsChanged: Qt.callLater(follow)
    property real wheelRest: 0
    function wheelBy(delta: real): void {
        if (!overflows)
            return;
        wheelRest += delta;
        let first = Math.min(topRow, maxTop);
        while (wheelRest >= 120) {
            wheelRest -= 120;
            first--;
        }
        while (wheelRest <= -120) {
            wheelRest += 120;
            first++;
        }
        first = Math.max(0, Math.min(first, maxTop));
        if (first === Math.min(topRow, maxTop))
            return;
        topRow = first;
        const e = rowEntry[currentIndex] ?? 0;
        if (e >= first && e < first + visibleRows)
            return;
        // the nearest row in view
        const want = e < first ? first : first + visibleRows - 1;
        let best = 0, bd = Infinity;
        rowEntry.forEach((en, r) => {
            if (en >= first && en < first + visibleRows && Math.abs(en - want) < bd) {
                bd = Math.abs(en - want);
                best = r;
            }
        });
        cursorRequested(best);
    }

    // For a dump: the scroll in whole rows, and whether the first or last row in view is cut.
    function scrollState(): var {
        const first = Math.min(topRow, maxTop);
        const lastBottom = (first + visibleRows) * pitch - (pitch - rowH) - scrollY + railRoom;
        return { top: first, visibleRows: visibleRows, entries: entries.length, overflows: overflows,
                 cutBottom: lastBottom > window.height + 0.5, rowH: rowH, pitch: pitch };
    }
    function rowAt(index: int): var {
        return rows.itemAt(rowEntry[index] ?? -1);
    }

    Card {
        id: card
        anchors.fill: parent
        s: root.s
        mark: true
        title: root.title
    }
    Label {
        anchors.right: parent.right
        anchors.rightMargin: card.margin
        y: Math.round((card.headerH - height) / 2)
        width: Math.min(implicitWidth, parent.width / 2)
        elide: Text.ElideRight
        s: root.s
        role: "small"
        font.letterSpacing: root.s
        text: root.subtitle
        color: Tokens.color.lightYellow
        opacity: 0.8
    }

    // The CONFIG (or twins) note: alert-tinted, with the alert bar.
    Item {
        id: noteBox
        x: card.margin
        y: card.headerH + root.u(14)
        width: parent.width - 2 * card.margin
        height: root.note !== "" ? noteText.implicitHeight + root.u(16) : 0
        visible: root.note !== ""
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Tokens.color.alert.r, Tokens.color.alert.g, Tokens.color.alert.b, 0.12)
        }
        Rectangle {
            width: root.u(8)
            height: parent.height
            color: Tokens.color.alert
        }
        Label {
            id: noteText
            x: root.u(22)
            y: root.u(8)
            width: parent.width - x - root.u(12)
            s: root.s
            role: "small"
            font.letterSpacing: Math.round(0.5 * root.s)
            wrapMode: Text.Wrap
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(size * 1.35)
            text: root.note
        }
    }

    // A clipped window on the rows; the kite hangs in its first selectorRoom px.
    Item {
        id: window
        x: Math.max(0, card.margin - root.u(4))
        y: (noteBox.visible ? noteBox.y + noteBox.height : card.headerH) + root.u(18)
        width: parent.width - x - card.margin
        // ends under the last row that fits whole (never a cut row over the card's foot)
        height: {
            const room = descBox.y - y - root.u(12);
            const n = Math.max(1, Math.floor((room - 2 * root.railRoom + root.pitch - root.rowH) / root.pitch));
            return n * root.pitch - (root.pitch - root.rowH) + 2 * root.railRoom;
        }
        clip: true

        Column {
            id: column
            x: root.selectorRoom
            y: root.railRoom - root.scrollY
            width: window.width - x - root.u(Tokens.shadow.boxX) - root.u(10)
            spacing: root.u(Tokens.space.listItemGap)

            Repeater {
                id: rows
                // By count: the rows stay the same items while their values change (a move changes the
                // page's rows, hidden or not, and rebuilding them all cost ~20 ms in one frame).
                model: root.entries.length
                Item {
                    id: entry
                    required property int index
                    readonly property var modelData: root.entries[index] ?? ({})
                    readonly property bool isGroup: modelData.group !== undefined
                    readonly property int row: root.rowEntry.indexOf(index)
                    width: column.width
                    height: root.rowH

                    Label {
                        visible: entry.isGroup
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: root.u(6)
                        s: root.s
                        role: "small"
                        text: String(entry.modelData.group ?? "")
                        color: Tokens.color.mediumGray
                    }
                    OptionRow {
                        visible: !entry.isGroup
                        width: parent.width
                        s: root.s
                        contentScale: Tokens.space.pickerOptionScale
                        option: entry.isGroup ? ({}) : { type: entry.modelData.type, label: entry.modelData.label,
                                                         values: entry.modelData.values ?? [], text: "" }
                        value: entry.modelData.index ?? null
                        dimmed: entry.modelData.dimmed === true
                        focused: root.focused && entry.row === root.currentIndex
                        onHoveredChanged: if (hovered) root.hoveredIndex(entry.row)
                        onStepped: dir => root.stepped(entry.row, dir)
                        onActivated: root.activated(entry.row)
                    }
                }
            }
        }

        WheelHandler {
            enabled: root.overflows
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => root.wheelBy(event.angleDelta.y)
        }
    }

    // The current row's description at the card's foot (the footer has no room for it, FR-069): a
    // light rule, then up to three lines; a fixed height, so the rows never jump.
    Item {
        id: descBox
        x: card.margin
        width: parent.width - 2 * card.margin
        height: root.u(104)
        y: parent.height - height - root.u(8)
        Rectangle {
            width: parent.width
            height: Tokens.vline(Tokens.line(Tokens.space.rule, root.s), root.dpr)
            color: Tokens.color.lightGray
        }
        Label {
            id: descText
            y: root.u(14)
            width: parent.width
            s: root.s
            role: "small"
            font.letterSpacing: Math.round(0.5 * root.s)
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(size * 1.35)
            text: root.description
            color: root.descriptionAlert ? Tokens.color.alert : Tokens.color.mediumGray
        }
    }
    function descriptionState(): var {
        return { text: descText.text, lines: descText.lineCount, truncated: descText.truncated };
    }

    // A thin scroll bar when the rows don't fit.
    Rectangle {
        visible: root.overflows
        x: parent.width - root.u(12)
        y: window.y
        width: root.u(4)
        height: Math.min(window.height, root.visibleRows * root.pitch - root.u(12))
        color: Qt.rgba(Tokens.color.darkGray.r, Tokens.color.darkGray.g, Tokens.color.darkGray.b, 0.18)
        Rectangle {
            width: parent.width
            y: Math.round(parent.height * Math.min(root.topRow, root.maxTop) / Math.max(1, root.entries.length))
            height: Math.round(parent.height * root.visibleRows / Math.max(1, root.entries.length))
            color: Tokens.color.darkGray
        }
    }
    readonly property Item windowItem: window
}
