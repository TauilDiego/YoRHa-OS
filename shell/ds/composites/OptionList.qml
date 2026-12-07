pragma ComponentBehavior: Bound

import QtQuick
import ".."

// Option column (spec 003): OptionRows one under the other, without the vertical strips (as in
// the mockup). When they don't fit, the column scrolls with `currentIndex` so the current row —
// its band, rails, shadow and kite — is always in view. spec 014 (T029): the wheel scrolls it too,
// one row per notch, while the rows don't fit; the cursor, if left out, comes to the nearest row in
// view through `cursorRequested(index)` (the parent owns `currentIndex`).
// The kite hangs in the first selectorRoom px of the list's own width, so nothing is clipped.
//   options: the category's options; values / dims: maps option id → value / dimmed.
//   focused: false → no row is highlighted (the options column without the focus).
// spec 013 (front A): enter(delay, kiteAt) is the cascade over the rows in view (FR-005, as the
// CursorList's). When the options change to another set (another category, `setKey`), the rows come
// in as the game's sublist (FR-008): OptionRow.enterLevel, levelStep apart.
// The rows are kept: row i always draws options[i], and a new `options` array only re-binds them
// (a provider's value, a live list that re-sorts or grows by one). A row is made only when the list
// is longer than it ever was; the rows past `count` wait hidden for the next longer set. A Repeater
// over the array itself re-made every row on every change: a scan that moves 40 networks one by one
// made ~1000 rows in a second, froze the page for 1–2 s and left hundreds of MB behind
// (fix-settings-troca-rapida).
Item {
    id: root

    property real s: 1
    property var options: []
    // Which set the rows show (the page's category, the live list's pane): a new one comes in as a
    // sublist (FR-008); a change inside the same set (values, re-sorting) never moves the rows.
    property string setKey: ""
    property var values: ({})
    property var dims: ({})
    property int currentIndex: 0
    property bool focused: false

    signal hoveredIndex(int index)
    signal stepped(int index, int dir)
    signal picked(int index, real value)
    signal activated(int index)
    signal cursorRequested(int index)

    readonly property int selectorRoom: Tokens.px(Tokens.space.selectorW + Tokens.space.selectorGap, s)
    readonly property int railRoom: Tokens.px(Tokens.space.railGap, s) + Tokens.line(Tokens.space.rail, s)
    readonly property int shadowRoom: Tokens.px(Tokens.shadow.boxX, s)
    readonly property int rowH: Tokens.px(Tokens.space.listItemH, s)
    readonly property int pitch: rowH + Tokens.px(Tokens.space.listItemGap, s)
    readonly property int count: options?.length ?? 0

    // --- spec 013 ------------------------------------------------------------------------------------
    readonly property string motionList: "list"
    property bool leaving: false                 // as the GroupedList's: the window widens
    function enter(delay: int, kiteAt: int): var {
        leaving = false;
        let d = delay, end = 0;
        const first = Math.round(scrollY / Math.max(1, pitch)) || 0;
        for (let i = 0; i < shown; i++) {
            const row = rows.itemAt(i) as OptionRow;
            if (!row)
                continue;
            row.enterLevel(0);
            if (i < first || i >= first + visibleRows) {
                row.complete();
                continue;
            }
            end = Math.max(end, row.enter(d, kiteAt));
            d += Tokens.motion.cascadeStep;
        }
        return { next: d, end: end };
    }

    // The set that came in last; a new one (shown, with motion) runs levelIn once the rows are synced.
    property string shownKey: ""
    property bool levelArmed: false
    Component.onCompleted: {
        shownKey = setKey;
        sync();
    }
    function sync(): void {
        while (slots.count < count)
            slots.append({ slot: slots.count });
        if (shownKey === setKey)
            return;
        if (!visible || Tokens.instant) {
            shownKey = setKey;
            return;
        }
        // Hidden in this same frame (the new texts never flash in), then levelIn staggers them in.
        for (let i = 0; i < shown; i++)
            (rows.itemAt(i) as OptionRow)?.hide();
        if (!levelArmed) {
            levelArmed = true;
            Qt.callLater(root.levelIn);
        }
    }
    function levelIn(): void {
        levelArmed = false;
        shownKey = setKey;
        const first = Math.round(scrollY / Math.max(1, pitch)) || 0;
        let k = 0;
        for (let i = 0; i < shown; i++) {
            const row = rows.itemAt(i) as OptionRow;
            if (!row)
                continue;
            if (i < first || i >= first + visibleRows)
                row.enterLevel(0);
            else
                row.enterLevel(k++ * Tokens.motion.levelStep);
        }
    }
    // A row made while a level-in waits starts hidden too.
    function rowMade(row: OptionRow): void {
        if (levelArmed)
            row.hide();
    }
    onVisibleChanged: if (!visible) shownKey = setKey

    // The row at `index` (OptionRow), e.g. for its geometry; null when out of range.
    function rowAt(index: int): var {
        return index >= 0 && index < count ? rows.itemAt(index) : null;
    }
    // The rows made that draw an option (the others wait hidden).
    readonly property int shown: Math.min(rows.count, count)

    // How many whole rows fit; a parent that wants no partial row sizes the list with fitHeight().
    readonly property int visibleRows: Math.max(1, Math.floor((height - 2 * railRoom + pitch - rowH) / pitch))
    function fitHeight(room: real): int {
        const n = Math.max(1, Math.floor((room - 2 * railRoom + pitch - rowH) / pitch));
        return n * pitch - (pitch - rowH) + 2 * railRoom;
    }

    // Scroll by whole rows, just enough to show row `currentIndex` with its rails. spec 014: kept in
    // rows (as the CursorList's), so a panel that grows never leaves the column scrolled for nothing.
    property int topRow: 0
    readonly property int maxTop: Math.max(0, count - visibleRows)
    readonly property real scrollY: Math.min(topRow, maxTop) * pitch
    function follow(): void {
        if (pitch <= 0)                          // still being built
            return;
        let first = Math.min(topRow, maxTop);
        if (currentIndex < first)
            first = currentIndex;
        else if (currentIndex >= first + visibleRows)
            first = currentIndex - visibleRows + 1;
        topRow = Math.max(0, Math.min(first, maxTop));
    }
    onCurrentIndexChanged: follow()
    onHeightChanged: Qt.callLater(follow)

    // One wheel notch (120) scrolls one row (spec 014).
    readonly property bool overflows: count > visibleRows
    property real wheelRest: 0                    // the wheel's turn not yet spent (touchpads)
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
        if (currentIndex >= first && currentIndex < first + visibleRows)
            return;
        cursorRequested(currentIndex < first ? first : first + visibleRows - 1);
    }
    WheelHandler {
        enabled: root.overflows
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheelBy(event.angleDelta.y)
    }
    onOptionsChanged: {
        const fresh = shownKey !== setKey;
        sync();
        if (fresh)
            topRow = 0;
        follow();
    }
    // spec 021 (junction): onOptionsChanged may run before `count` follows the new array (SYSTEM opened right on a row of
    // a longer category, `settings openAt`, in a fresh shell: the rows past the old count were never made); the rows
    // follow the count too.
    onCountChanged: sync()
    onSetKeyChanged: {
        sync();
        topRow = 0;
        follow();
    }

    // A clipped window on the rows; the column moves up by scrollY (whole rows).
    Item {
        width: root.width + (root.leaving ? root.width * Tokens.motion.leaveStretch : 0)
        height: root.height
        clip: true

        Column {
            id: column
            x: root.selectorRoom
            y: root.railRoom - root.scrollY
            width: root.width - x - root.shadowRoom
            spacing: Tokens.px(Tokens.space.listItemGap, root.s)

            // One slot per row ever needed, only grown (sync): the rows stay made.
            ListModel {
                id: slots
            }

            Repeater {
                id: rows
                model: slots

                OptionRow {
                    required property int index
                    readonly property var entry: root.options[index] ?? null

                    visible: index < root.count
                    width: column.width
                    s: root.s
                    option: entry ?? ({})
                    value: root.values[entry?.id] ?? null
                    dimmed: root.dims[entry?.id] === true
                    focused: root.focused && index === root.currentIndex

                    Component.onCompleted: root.rowMade(this)
                    onHoveredChanged: if (hovered) root.hoveredIndex(index)
                    onStepped: dir => root.stepped(index, dir)
                    onPicked: v => root.picked(index, v)
                    onActivated: root.activated(index)
                }
            }
        }
    }
}
