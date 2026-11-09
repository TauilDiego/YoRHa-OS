pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../services"
import "../strings"

// The pause menu's DISPLAYS (spec 018, FR-001 to FR-004): page B of the approved prototype, the list of
// screens on the left and the map on the right, with the set of screens in the header. It draws the
// Displays service and nothing else; the service talks to the compositor through the adapter.
// FRONT 0 (T008) is the skeleton: the header, an empty list column and an empty map, the page's
// interface to the pause menu (enter, leave, restart, keys, footerLeft, geometry, dumpState) and the
// dump. Front B draws the list, the options, the map and the dialogs here and in shell/pause/displays/
// (ScreenList, ScreenOptions, ArrangeMap, ScreenCard, KeepDialog, Identify).
FocusScope {
    id: root

    property real s: 1
    property real startY: Tokens.space.pauseBodyY
    property bool stretch: false
    property bool active: false              // the tab is open and the menu has the keyboard

    signal closeRequested()
    signal leaving()

    function u(v: real): int {
        return Tokens.px(v, root.s);
    }
    function hx(v: real): int {
        return stretch ? Math.round(v * width / Tokens.space.popupW) : u(v);
    }

    readonly property var screens: Displays.screens
    property int index: 0
    readonly property var current: screens[Math.min(index, screens.length - 1)] ?? null

    // --- the footer ----------------------------------------------------------------------------------
    readonly property string footerLeft: {
        const sc = current, D = Strings.displays;
        if (!sc)
            return "";
        const desc = sc.embedded ? D.builtInScreen : (sc.description || sc.name);
        if (!sc.enabled)
            return D.footerOff.arg(sc.name);
        if (sc.mirrorOf)
            return D.footerMirror.arg(sc.name).arg(desc).arg(sc.mirrorOf);
        return D.footerOn.arg(sc.name).arg(desc).arg(sc.lw).arg(sc.lh);
    }
    readonly property var keys: {
        const K = Strings.settings;
        return [{ key: K.keyUpDown, label: K.select }, { key: K.keyEnter, label: Strings.displays.options },
                { key: K.keyEsc, label: K.close }];
    }

    function restart(): void {
        index = 0;
    }
    function enter(): void {
        Displays.watching = true;
    }
    function leave(): void {
        Displays.watching = false;
    }
    onActiveChanged: Displays.watching = active

    function rectOf(item: Item): var {
        if (!item)
            return null;
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }
    function geometry(): var {
        return { item: null, value: null, columns: { left: rectOf(list), right: rectOf(map) } };
    }
    // The page's part of `displays dump` (contracts/ipc.md); Displays.dump(page) adds the rest.
    function pageState(): var {
        return {
            focus: { list: "screens", screen: current?.id ?? "", option: "" },
            dimmed: Displays.available ? {} : { "all.apply": Displays.applyReason },
            geometry: { s: Math.round(s * 1000) / 1000, header: rectOf(header), list: rectOf(list), map: rectOf(map),
                        cards: [], plate: null, footer: null, dialog: null },
            dialogOn: [],
            lost: []
        };
    }
    function dumpState(): var {
        return Displays.dump(pageState());
    }

    Item {
        id: keysItem
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const n = root.screens.length;
            event.accepted = true;
            if (event.key === Qt.Key_Up && n > 0)
                root.index = (root.index - 1 + n) % n;
            else if (event.key === Qt.Key_Down && n > 0)
                root.index = (root.index + 1) % n;
            else if (event.key === Qt.Key_Escape)
                root.closeRequested();
            else
                event.accepted = false;
        }
    }

    readonly property int topY: u(startY)
    readonly property int bottomY: height - u(Tokens.space.popupH - 820) - u(24)

    // The set of screens, in the header's corner: "PROFILE eDP-1 + DELL P2425HE".
    Label {
        id: header
        anchors.right: map.right
        y: root.topY
        s: root.s
        role: "small"
        text: `${Strings.displays.profile} ${Displays.screenSet.label}`
        elide: Text.ElideLeft
        width: Math.min(implicitWidth, map.width)
        horizontalAlignment: Text.AlignRight
    }

    // The list of screens (front B: ScreenList / ScreenOptions).
    Item {
        id: list
        x: root.hx(48)
        y: root.topY
        width: root.u(380)
        height: root.bottomY - y
    }

    // The map (front B: ArrangeMap, cards on dotted paper).
    Rectangle {
        id: map
        x: root.hx(48 + 380 + 48)
        y: root.topY + root.u(40)
        width: root.stretch ? root.width - x - root.hx(48) : root.u(Tokens.space.popupW - 48 - 380 - 48 - 48)
        height: root.bottomY - y
        color: Tokens.color.darkYellow
    }
}
