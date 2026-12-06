pragma ComponentBehavior: Bound

import QtQuick
import "../../ds"
import "../../ds/composites"
import "../../services"
import "../../strings"

// spec 021, front C (FR-038, R10, SC-008): the tray's apps as SYSTEM rows, one per app the tray knows (running, and the
// hidden ones kept in tray.json), each with ◂ Pinned / Drawer / Hidden ▸. The same rows in the TRAY card (TrayPopup)
// and in SYSTEM › Top bar › Tray apps (TrayAppsPane): the OptionRow of the SYSTEM, a "choice" with the three places.
// ←→ (or the arrows) change the place at once (Tray.setPlace: the bar follows); Enter activates the app; a right click
// (or Shift+Enter / the Menu key) asks for its menu (`menuRequested`). The list fits `maxBody` and scrolls by whole rows
// (keys and wheel, one notch one row); the pointer moves the cursor only after it really moved.
Item {
    id: root

    property real s: 1
    property real maxBody: 600
    property bool focused: true
    property int cursor: 0

    signal menuRequested(string id, Item row)

    readonly property var apps: Tray.items
    readonly property var places: ["pinned", "drawer", "hidden"]
    readonly property var placeTexts: places.map(p => String(Strings.tray.places[p] ?? p))
    readonly property int count: apps.length
    function optionOf(a: var): var {
        return { id: a.id, type: "choice", label: a.title + (a.live ? "" : ` (${Strings.tray.notRunning})`), values: placeTexts };
    }

    readonly property int selectorRoom: Tokens.px(Tokens.space.selectorW + Tokens.space.selectorGap, s)
    readonly property int rowH: Tokens.px(Tokens.space.listItemH, s)
    readonly property int pitch: rowH + Tokens.px(Tokens.space.listItemGap, s)
    readonly property int railRoom: Tokens.px(Tokens.space.railGap + Tokens.space.rail, s)
    readonly property int visibleRows: Math.max(1, Math.min(count, Math.floor((maxBody - 2 * railRoom + pitch - rowH) / pitch)))
    property int first: 0
    readonly property int last: Math.min(count, first + visibleRows) - 1
    readonly property bool overflows: count > visibleRows

    implicitHeight: count > 0 ? visibleRows * pitch - (pitch - rowH) + 2 * railRoom : rowH

    function clampFirst(): void {
        first = Math.max(0, Math.min(first, count - visibleRows));
    }
    function follow(): void {
        if (cursor < first)
            first = cursor;
        else if (cursor > first + visibleRows - 1)
            first = cursor - visibleRows + 1;
        clampFirst();
    }
    onCountChanged: {
        if (cursor >= count)
            cursor = Math.max(0, count - 1);
        clampFirst();
    }
    onVisibleRowsChanged: follow()
    onCursorChanged: follow()

    function step(i: int, dir: int): void {
        const a = apps[i];
        if (!a)
            return;
        const at = places.indexOf(a.place);
        const next = Math.max(0, Math.min(places.length - 1, at + dir));
        if (next !== at)
            Tray.setPlace(a.id, places[next]);
    }
    function activate(i: int): void {
        const a = apps[i];
        if (a && a.live)
            Tray.activate(a.id);
    }
    function askMenu(i: int): void {
        const a = apps[i];
        const r = rowAt(i);
        if (a && a.live && a.hasMenu && r)
            menuRequested(a.id, r);
    }
    // ↑↓ ←→ Enter (Shift+Enter / Menu: the app's menu); true when used
    function handleKey(event: var): bool {
        const k = event.key;
        if (count === 0)
            return false;
        if (k === Qt.Key_Up || k === Qt.Key_Down) {
            cursor = ((cursor + (k === Qt.Key_Up ? -1 : 1)) % count + count) % count;
            return true;
        }
        if (k === Qt.Key_Left || k === Qt.Key_Right) {
            step(cursor, k === Qt.Key_Left ? -1 : 1);
            return true;
        }
        if (k === Qt.Key_Menu || ((k === Qt.Key_Return || k === Qt.Key_Enter) && (event.modifiers & Qt.ShiftModifier))) {
            askMenu(cursor);
            return true;
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            activate(cursor);
            return true;
        }
        return false;
    }
    property real wheelRest: 0
    function wheelBy(delta: real): void {
        if (!overflows)
            return;
        wheelRest += delta;
        let f = first;
        while (wheelRest >= 120) {
            wheelRest -= 120;
            f--;
        }
        while (wheelRest <= -120) {
            wheelRest += 120;
            f++;
        }
        first = f;
        clampFirst();
        if (cursor < first)
            cursor = first;
        else if (cursor > last)
            cursor = last;
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheelBy(event.angleDelta.y)
    }
    property bool pointerMoved: false
    HoverHandler {
        property point last: Qt.point(NaN, NaN)
        onPointChanged: {
            const p = point.scenePosition;
            if (p.x === last.x && p.y === last.y)
                return;
            const firstEv = isNaN(last.x);
            last = p;
            if (!firstEv)
                root.pointerMoved = true;
        }
    }

    // FR-029: kept in step by id (insert / move / remove), never rebuilt, so no row is recreated when an app changes
    ListModel { id: appsModel }
    readonly property var ids: apps.map(a => a.id)
    function sync(): void {
        for (let i = appsModel.count - 1; i >= 0; i--)
            if (!ids.includes(appsModel.get(i).itemId))
                appsModel.remove(i);
        for (let i = 0; i < ids.length; i++) {
            let at = -1;
            for (let j = 0; j < appsModel.count; j++)
                if (appsModel.get(j).itemId === ids[i]) {
                    at = j;
                    break;
                }
            if (at < 0)
                appsModel.insert(i, { itemId: ids[i] });
            else if (at !== i)
                appsModel.move(at, i, 1);
        }
    }
    onIdsChanged: sync()
    Component.onCompleted: sync()

    Item {
        id: view
        width: root.width
        height: root.implicitHeight
        clip: true

        Repeater {
            model: appsModel
            delegate: OptionRow {
                id: row
                required property int index
                required property string itemId
                readonly property var modelData: Tray.byId[itemId] ?? ({ id: itemId, title: itemId, place: "drawer", live: false })
                x: root.selectorRoom
                y: root.railRoom + (index - root.first) * root.pitch
                width: root.width - root.selectorRoom - Tokens.px(8, root.s)
                visible: index >= root.first && index <= root.last
                s: root.s
                option: root.optionOf(modelData)
                value: root.places.indexOf(modelData.place)
                focused: root.focused && index === root.cursor
                onHoveredChanged: if (hovered && root.pointerMoved) root.cursor = index
                onStepped: dir => {
                    root.cursor = index;
                    root.step(index, dir);
                }
                onActivated: {
                    root.cursor = index;
                    root.activate(index);
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: {
                        root.cursor = row.index;
                        root.askMenu(row.index);
                    }
                }
            }
        }
    }

    function rowAt(i: int): Item {
        for (let k = 0; k < view.children.length; k++) {
            const c = view.children[k];
            if (c && c.index === i)
                return c;
        }
        return null;
    }
    function rowBox(i: int): var {
        const c = rowAt(i);
        if (!c || !c.visible)
            return null;
        const p = c.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(c.width), h: Math.round(c.height) };
    }
    function dumpRows(): var {
        return apps.map(a => ({ id: a.id, label: a.title, value: String(Strings.tray.places[a.place] ?? a.place), dimmed: !a.live, reason: a.live ? "" : "not-running" }));
    }
}
