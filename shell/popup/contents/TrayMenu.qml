pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../../ds"
import "../../ds/base"
import "../../ds/primitives"
import "../../services"
import "../../strings"

// spec 021, front C (FR-027, FR-028, FR-032, SC-004, SC-008; research R4, probe T3): the app's own menu in the popup
// card, without a band (the 013's choice window): rows, separators, check boxes and radios, dimmed rows and submenus,
// drawn by the shell from a QsMenuOpener over Tray.item(id).menu (or Tray.menuOf(id) under a fixture). display() is
// never used. The opener only exists while the card is open (this content lives in the card's Loader).
// Probe T3: the opener never blocks; while the app has not answered, `children` is empty with no signal. So: the menu
// is "loading" while there are no children; after 150 ms the loading ring shows; after 3 s, "No answer from the app."
// The app leaving (its item gone) closes the card at once.
// Submenus: shown in place of the menu, with a first row "◂ <parent>" that goes back (← too). (Side by side, as a
// second choice window, needs a second card from the layer: front B / junction, frente-c-pedidos.md.)
// Keys: ↑↓ move (wrapping, over separators and dimmed rows), Enter picks (or opens a submenu), → opens a submenu,
// ← goes back; Esc is the card's (closes). The list fits under the bar and scrolls by whole rows (keys, wheel: one
// notch one row); the pointer moves the cursor only after it really moved.
PopupContent {
    id: root

    property string forItem: ""                  // the gallery: this item's menu, never talking to Popups
    readonly property string itemId: forItem !== "" ? forItem : Popups.menuItem
    readonly property var entry: Tray.byId[itemId] ?? null
    title: ""
    wide: 460

    // --- the source: a stack of menus (the root, then each submenu opened) -------------------------------
    // real: QsMenuHandle objects (the item's menu, then QsMenuEntry); fixture: arrays of entries
    property var stack: []
    readonly property int depth: Math.max(1, stack.length)
    readonly property var current: stack.length > 0 ? stack[stack.length - 1] : null

    // One opener per level (up to three), all kept while the card is open: a submenu's entries only live while its parent's opener does
    // (re-pointing one opener at the entry closes the parent and the children never come).
    QsMenuOpener {
        id: opener0
        menu: !Tray.fixture ? (root.stack[0]?.handle ?? null) : null
    }
    QsMenuOpener {
        id: opener1
        menu: !Tray.fixture && root.stack.length > 1 ? (root.stack[1]?.handle ?? null) : null
    }
    QsMenuOpener {
        id: opener2
        menu: !Tray.fixture && root.stack.length > 2 ? (root.stack[2]?.handle ?? null) : null
    }
    readonly property var lastOpener: stack.length > 2 ? opener2 : stack.length > 1 ? opener1 : opener0
    readonly property var children_: Tray.fixture ? null : (lastOpener.children ? lastOpener.children.values : [])

    // Rows: { key, text, separator, button: none|check|radio, checked, sub, enabled, ref }
    readonly property var entries: {
        if (!current)
            return [];
        if (Tray.fixture) {
            const src = Array.isArray(current.items) ? current.items : [];
            return src.map((m, i) => ({
                key: String(m?.id ?? i),
                text: String(m?.text ?? ""),
                separator: m?.separator === true,
                button: m?.check === true ? "check" : m?.radio === true ? "radio" : "none",
                checked: m?.checked === true,
                sub: Array.isArray(m?.submenu) && m.submenu.length > 0,
                enabled: m?.enabled !== false,
                ref: m
            }));
        }
        return (children_ ?? []).map((e, i) => ({
            key: String(i),
            text: String(e?.text ?? "").replace(/_(?=[^_])/g, ""),     // mnemonics ("_Quit")
            separator: e?.isSeparator === true,
            button: e?.buttonType === 1 ? "check" : e?.buttonType === 2 ? "radio" : "none",
            checked: e?.checkState === Qt.Checked,
            sub: e?.hasChildren === true,
            enabled: e?.enabled !== false,
            ref: e
        }));
    }
    // With a submenu open, the first row goes back
    readonly property var rowsAll: depth > 1
        ? [{ key: "back", text: "◂ " + String(current?.label ?? ""), separator: false, button: "none", checked: false, sub: false, enabled: true, ref: null, back: true }].concat(entries)
        : entries

    // --- state (data-model "Menu do app"): loading, ready, no-answer, gone --------------------------------
    property real openedAt: Date.now()
    property bool slow: false                    // 150 ms without children: the ring
    property bool noAnswer: false                // 3 s without children
    readonly property string state_: !entry ? "gone" : entries.length > 0 ? "ready" : noAnswer ? "no-answer" : "loading"
    property int readyMs: -1                     // ms from the card's opening (or the submenu's) to the first rows
    onState_Changed: if (state_ === "ready" && readyMs < 0) readyMs = Date.now() - openedAt
    menu: ({ state: state_, depth: depth, count: entries.length, readyMs: readyMs, slow: slow })
    Timer {
        id: slowTimer
        interval: 150
        running: root.state_ === "loading" && !root.slow
        onTriggered: root.slow = true
    }
    Timer {
        id: answerTimer
        interval: 3000
        running: root.state_ === "loading" && !root.noAnswer
        onTriggered: root.noAnswer = true
    }
    function restartWait(): void {
        readyMs = -1;
        slow = false;
        noAnswer = false;
        openedAt = Date.now();
    }
    // the app left: no menu on nothing. Later, not inside the change: closing clears itemId, which `entry` reads (a binding loop).
    onEntryChanged: if (!entry && itemId !== "" && forItem === "") goneTimer.restart()
    Timer {
        id: goneTimer
        interval: 0
        onTriggered: if (!root.entry && root.forItem === "") Popups.closeNow()
    }
    onItemIdChanged: reset()
    Component.onCompleted: reset()
    function reset(): void {
        restartWait();
        cursor = -1;
        scrollFirst = 0;
        if (itemId === "") {
            stack = [];
            return;
        }
        stack = Tray.fixture ? [{ items: Tray.menuOf(itemId), label: "" }]
                             : [{ handle: Tray.item(itemId)?.menu ?? null, label: "" }];
    }
    function openSub(i: int): void {
        const r = rowsAll[i];
        if (!r || !r.sub || !r.enabled || stack.length >= 3)       // three levels deep at most
            return;
        pendingFrom = -1;
        stack = stack.concat([Tray.fixture ? { items: r.ref.submenu, label: r.text, from: i } : { handle: r.ref, label: r.text, from: i }]);
        restartWait();
        cursor = -1;
        scrollFirst = 0;
        Qt.callLater(() => { if (root.cursor < 0) root.cursor = root.firstRow(); });
    }
    property int pendingFrom: -1                 // the row to come back to once the parent's rows are there
    function takeFrom(): void {
        if (pendingFrom >= 0 && selectable(pendingFrom)) {
            cursor = pendingFrom;
            pendingFrom = -1;
            follow();
        } else if (cursor < 0)
            cursor = firstRow();
    }
    function back(): bool {
        if (stack.length <= 1)
            return false;
        const from = stack[stack.length - 1].from ?? -1;  // back on the row that opened the submenu
        stack = stack.slice(0, stack.length - 1);
        restartWait();
        cursor = -1;
        scrollFirst = 0;
        pendingFrom = from;
        Qt.callLater(() => root.takeFrom());
        return true;
    }
    function choose(i: int): void {
        const r = rowsAll[i];
        if (!r || r.separator || !r.enabled)
            return;
        if (r.back) {
            back();
            return;
        }
        if (r.sub) {
            openSub(i);
            return;
        }
        if (Tray.fixture)
            console.info(`tray: menu ${itemId} "${r.text}" (fixture)`);
        else
            r.ref?.triggered();
        Popups.close();
    }

    // --- the cursor and the scroll ------------------------------------------------------------------------
    property int cursor: -1
    function selectable(i: int): bool {
        const r = rowsAll[i];
        return !!r && !r.separator && r.enabled;
    }
    function nextSelectable(from: int, dir: int): int {
        const n = rowsAll.length;
        for (let k = 1; k <= n; k++) {
            const i = (((from + dir * k) % n) + n) % n;
            if (selectable(i))
                return i;
        }
        return -1;
    }
    // the first row the cursor takes: in a submenu, its first entry (not the way back)
    function firstRow(): int {
        const n = depth > 1 && rowsAll.length > 1 ? nextSelectable(0, 1) : -1;
        return n > 0 ? n : nextSelectable(-1, 1);
    }
    onRowsAllChanged: {
        if (pendingFrom >= 0 && selectable(pendingFrom)) {
            takeFrom();
            clampScroll();
            return;
        }
        if (cursor >= rowsAll.length || (cursor >= 0 && !selectable(cursor)) || (cursor <= 0 && depth > 1))
            cursor = firstRow();
        if (cursor < 0 && rowsAll.length > 0)
            cursor = firstRow();
        clampScroll();
    }
    function keys(event: var): bool {
        const k = event.key;
        if (k === Qt.Key_Up || k === Qt.Key_Down) {
            const n = nextSelectable(cursor < 0 ? (k === Qt.Key_Up ? 0 : -1) : cursor, k === Qt.Key_Up ? -1 : 1);
            if (n >= 0)
                cursor = n;
            follow();
            return true;
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            choose(cursor);
            return true;
        }
        if (k === Qt.Key_Right) {
            if (cursor >= 0 && rowsAll[cursor]?.sub)
                openSub(cursor);
            return true;
        }
        if (k === Qt.Key_Left)
            return back() || true;
        return false;
    }

    readonly property real u1: Tokens.px(1, s)
    readonly property int padY: Tokens.px(14, s)
    readonly property int padX: Tokens.px(16, s)
    readonly property int selectorRoom: Tokens.px(Tokens.space.selectorW + Tokens.space.selectorGap, s)
    readonly property int rowH: Tokens.px(Tokens.space.listItemH, s)
    readonly property int rowGap: Tokens.px(8, s)
    readonly property int sepH: Tokens.px(18, s)
    function heightOf(i: int): int {
        return rowsAll[i]?.separator ? sepH : rowH + rowGap;
    }
    // The body's ceiling is the card's `maxBody` (under the bar, down to the screen's bottom margin).
    property int scrollFirst: 0
    // rows that fit from `first` on
    function fitFrom(first: int): int {
        let h = 0, n = 0;
        const room = maxBody - 2 * padY;
        for (let i = first; i < rowsAll.length; i++) {
            const hi = heightOf(i);
            if (h + hi - (rowsAll[i]?.separator ? 0 : rowGap) > room)
                break;
            h += hi;
            n++;
        }
        return Math.max(1, n);
    }
    readonly property int shownCount: rowsAll.length > 0 ? Math.min(rowsAll.length - scrollFirst, fitFrom(scrollFirst)) : 0
    readonly property int lastShown: scrollFirst + shownCount - 1
    readonly property bool overflows: scrollFirst > 0 || lastShown < rowsAll.length - 1
    function maxFirst(): int {
        // the smallest first that still shows the last row
        for (let f = 0; f < rowsAll.length; f++)
            if (f + fitFrom(f) >= rowsAll.length)
                return f;
        return 0;
    }
    function clampScroll(): void {
        scrollFirst = Math.max(0, Math.min(scrollFirst, maxFirst()));
    }
    function follow(): void {
        if (cursor < 0)
            return;
        if (cursor < scrollFirst)
            scrollFirst = cursor;
        else
            while (cursor > scrollFirst + fitFrom(scrollFirst) - 1 && scrollFirst < rowsAll.length - 1)
                scrollFirst++;
        clampScroll();
    }
    property real wheelRest: 0
    function wheelBy(delta: real): void {
        wheelRest += delta;
        let f = scrollFirst;
        while (wheelRest >= 120) {
            wheelRest -= 120;
            f--;
        }
        while (wheelRest <= -120) {
            wheelRest += 120;
            f++;
        }
        scrollFirst = f;
        clampScroll();
        if (cursor >= 0 && (cursor < scrollFirst || cursor > lastShown))
            cursor = cursor < scrollFirst ? nextSelectable(scrollFirst - 1, 1) : nextSelectable(lastShown + 1, -1);
    }
    function offsetOf(i: int): int {
        let y = 0;
        for (let k = 0; k < i; k++)
            y += heightOf(k);
        return y;
    }
    readonly property int bodyH: {
        if (shownCount <= 0)
            return rowH;
        let h = 0;
        for (let i = scrollFirst; i <= lastShown; i++)
            h += heightOf(i);
        return h - (rowsAll[lastShown]?.separator ? 0 : rowGap);
    }

    rows: rowsAll.map(r => ({ id: r.key, label: r.separator ? "—" : r.text, value: r.button === "none" ? (r.sub ? "▸" : "") : (r.checked ? "on" : "off"),
                              dimmed: !r.enabled, reason: r.separator ? "separator" : r.back ? "back" : r.button }))
    list: ({ items: rowsAll.length, count: rowsAll.length, first: scrollFirst, last: lastShown, cut: false, cutBottom: false,
             busy: state_ === "loading", cursor: cursor })

    implicitHeight: 2 * padY + (state_ === "ready" ? bodyH : rowH)

    // The pointer: only a real move lets hover take the cursor (FR-021)
    property bool pointerMoved: false
    HoverHandler {
        property point last: Qt.point(NaN, NaN)
        onPointChanged: {
            const p = point.scenePosition;
            if (p.x === last.x && p.y === last.y)
                return;
            const first = isNaN(last.x);
            last = p;
            if (!first)
                root.pointerMoved = true;
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheelBy(event.angleDelta.y)
    }

    // --- loading / no answer ---------------------------------------------------------------------------
    Row {
        x: root.selectorRoom + root.padX
        y: root.padY
        height: root.rowH
        spacing: Tokens.px(14, root.s)
        visible: root.state_ !== "ready"
        LoadingRing {
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            size: 26
            visible: root.state_ === "loading" && root.slow
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            role: "listButton"
            visible: root.state_ === "no-answer"
            text: Strings.tray.noAnswer
            color: Tokens.color.darkGray
        }
    }

    // --- the rows ------------------------------------------------------------------------------------------
    Item {
        id: view
        x: 0
        y: root.padY - Tokens.px(Tokens.space.railGap + Tokens.space.rail, root.s)
        width: root.width
        height: root.bodyH + 2 * Tokens.px(Tokens.space.railGap + Tokens.space.rail, root.s)
        clip: true
        visible: root.state_ === "ready"

        Repeater {
            model: root.rowsAll
            delegate: Item {
                id: row
                required property int index
                required property var modelData
                readonly property bool inView: index >= root.scrollFirst && index <= root.lastShown
                x: root.selectorRoom + root.padX
                y: Tokens.px(Tokens.space.railGap + Tokens.space.rail, root.s) + root.offsetOf(index) - root.offsetOf(root.scrollFirst)
                width: root.width - x - root.padX
                height: modelData.separator ? root.sepH : root.rowH
                visible: inView

                Rule {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    visible: row.modelData.separator
                    s: root.s
                    kind: "plain"
                    color: Tokens.color.mediumGray
                }

                ListItem {
                    id: li
                    visible: !row.modelData.separator
                    width: parent.width
                    s: root.s
                    variant: "plain"
                    text: row.modelData.text
                    trailing: row.modelData.sub ? "▸" : ""
                    showMark: row.modelData.button === "none"
                    state: !row.modelData.enabled ? "dimmed" : row.index === root.cursor ? "hovered" : "normal"
                    onHoveredChanged: if (hovered && root.pointerMoved && root.selectable(row.index)) root.cursor = row.index
                    onClicked: root.choose(row.index)
                }
                // check box / radio in the square's place
                Rectangle {
                    visible: !row.modelData.separator && row.modelData.button !== "none"
                    x: li.pad
                    anchors.verticalCenter: parent.verticalCenter
                    width: Tokens.px(Tokens.space.square, root.s)
                    height: width
                    rotation: row.modelData.button === "radio" ? 45 : 0
                    scale: row.modelData.button === "radio" ? 0.75 : 1
                    readonly property color ink: li.inkW > li.pad ? Tokens.color.lightYellow : Tokens.color.darkGray
                    color: row.modelData.checked ? ink : "transparent"
                    border.width: Math.max(1, Tokens.px(2, root.s))
                    border.color: ink
                    opacity: row.modelData.enabled ? 1 : 0.45
                }
            }
        }
    }

    // --- for the tests' clicks ------------------------------------------------------------------------------
    function rowBox(i: int): var {
        for (let k = 0; k < view.children.length; k++) {
            const c = view.children[k];
            if (c && c.index === i && c.visible) {
                const p = c.mapToItem(null, 0, 0);
                return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(c.width), h: Math.round(c.height) };
            }
        }
        return null;
    }
}
