pragma ComponentBehavior: Bound

import QtQuick
import ".."
import "../base"
import "../primitives"

// spec 020 (front 0, contracts/ui-components.md): a live list under a SYSTEM page's fixed rows (the
// networks, the Bluetooth devices). A caption with the count and, while `busy`, the loading ring; then
// OptionRows of type info, one per row, that scroll by whole rows (the OptionList's rule: the list fits
// its room and never runs into the footer; the wheel scrolls one row per notch). With no row, `emptyText`
// sits where the rows would be.
//   rows: [{ id, label, text, dim, meter }] (text is the row's value on the right; dim draws it dimmed;
//   meter, 0–4, optional: 4 squares after the text, e.g. the Wi-Fi signal, spec 020 A06)
// Keys are the page's: it only follows `currentIndex` and `focused`.
Item {
    id: root

    property real s: 1
    property string caption: ""
    property var rows: []
    property string setKey: ""                   // which list it is (OptionList.setKey): a new one comes in as a sublist
    property bool busy: false
    property string emptyText: ""
    property int currentIndex: -1
    property bool focused: false

    signal hoveredIndex(int index)
    signal activated(int index)
    signal cursorRequested(int index)

    readonly property int count: rows?.length ?? 0
    readonly property int captionH: Tokens.px(34, s)
    readonly property alias list: options
    readonly property alias selectorRoom: options.selectorRoom
    function rowAt(i: int): var {
        return options.rowAt(i);
    }
    // The height this list takes to fit `room` with whole rows.
    function fitHeight(room: real): int {
        return captionH + options.fitHeight(room - captionH);
    }

    Row {
        x: options.selectorRoom
        height: root.captionH
        spacing: Tokens.px(14, root.s)

        Label {
            s: root.s
            role: "small"
            upper: true
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            text: root.caption
        }
        Label {
            s: root.s
            role: "small"
            text: String(root.count)
            color: Tokens.color.mediumGray
        }
        LoadingRing {
            s: root.s
            size: 22
            visible: root.busy
            running: root.busy && root.visible
        }
    }

    OptionList {
        id: options
        y: root.captionH
        width: root.width
        height: fitHeight(root.height - root.captionH)
        s: root.s
        setKey: root.setKey
        options: (root.rows ?? []).map(r => ({ id: String(r.id), label: String(r.label ?? ""), type: "info", text: String(r.text ?? ""), meter: Number.isInteger(r.meter) ? r.meter : -1 }))
        values: ({})
        dims: {
            const m = {};
            for (const r of root.rows ?? [])
                m[String(r.id)] = r.dim === true;
            return m;
        }
        currentIndex: Math.max(0, root.currentIndex)
        focused: root.focused && root.currentIndex >= 0
        onHoveredIndex: index => root.hoveredIndex(index)
        onActivated: index => root.activated(index)
        onCursorRequested: index => root.cursorRequested(index)
    }

    Label {
        x: options.selectorRoom
        y: root.captionH + options.railRoom
        width: root.width - options.selectorRoom - options.shadowRoom
        visible: root.count === 0 && text !== ""
        s: root.s
        role: "standard"
        wrapMode: Text.Wrap
        color: Tokens.color.mediumGray
        text: root.emptyText
    }
}
