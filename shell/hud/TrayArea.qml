pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import "../ds"
import "../ds/primitives"
import "../services"

// spec 021 (FR-029, FR-030, FR-036 to FR-040, SC-014): the tray on the bar, left to right: the drawer (opens to the
// left, between the arrow and UPDATE), the drawer's arrow (the values' triangle, 11 × 16 game px; ◂ closed, ▸ open) and
// the pinned icons. No item at all: nothing, not even the arrow (it stays with only pinned ones, to reach TRAY).
// The drawer: the pointer still on the arrow drawerHover (150 ms) opens it in drawerOpen (200 ms), the icons coming in
// drawerStagger (33 ms) apart, nearest the arrow first; it folds in drawerClose (135 ms) drawerGrace (300 ms) after the
// pointer left the arrow and the drawer, and never while the menu of one of its icons is open. Reduce motion: at once.
// It shows only the icons that fit before the center block (FR-005, FR-040); the rest stay in TRAY.
// A click on the arrow (left or right) opens TRAY (FR-038). Every Repeater is keyed by id (a ListModel kept in step by
// id, never rebuilt: FR-029), so no icon jumps when an item changes or another comes or goes.
Item {
    id: root

    property var hud: null
    // px the open drawer's icons may take (set by the right block; < 0: measured here against the center block)
    property real room: -1
    // the gallery (T098): 0 = drawn closed, 1 = drawn open, never touching Tray.drawerOpen; -1 = the bar's own drawer
    property int forced: -1

    readonly property real s: hud?.s ?? 1
    readonly property int iconW: Tokens.px(Tokens.space.trayIcon, s)
    readonly property int gap: Tokens.px(Tokens.space.barIconGap, s)
    readonly property int pitch: iconW + gap
    readonly property int arrowW: Tokens.px(Tokens.space.trayArrowW, s)
    readonly property int arrowH: Tokens.px(Tokens.space.trayArrowH, s)
    readonly property string screenName: hud?.monitorName ?? ""

    readonly property bool anyLive: Tray.items.some(i => i.live)
    readonly property bool shown: Tray.enabled && anyLive

    // --- the drawer's state (per bar; Tray.drawerOpen is what the dump and IPC see) ----------------------
    readonly property bool open: forced >= 0 ? forced === 1 && shown : Tray.drawerOpen && (Tray.drawerScreen === "" || Tray.drawerScreen === screenName) && shown
    // a menu of one of the drawer's icons holds it open (FR-037)
    readonly property bool held: heldNow()
    function heldNow(): bool {
        return Popups.kind === "traymenu" && Tray.drawer.includes(Popups.menuItem);
    }
    property bool arrowHover: false
    property bool drawerHover: false
    readonly property bool hovering: arrowHover || drawerHover

    function setOpen(o: bool): void {
        if (forced >= 0)
            return;
        if (o) {
            measureRoom();
            Tray.drawerScreen = screenName;
            Tray.drawerOpen = true;
        } else if (open) {
            Tray.drawerOpen = false;
            Tray.drawerScreen = "";
        }
    }
    Timer {
        id: hoverOpen
        interval: Tokens.motion.drawerHover
        onTriggered: if (root.arrowHover && root.shown) root.setOpen(true)
    }
    Timer {
        id: grace
        interval: Tokens.motion.drawerGrace
        onTriggered: if (!root.arrowHover && !root.drawerHover && !root.heldNow()) root.setOpen(false)
    }
    // (the handlers read arrowHover / drawerHover themselves: `hovering` may not be re-evaluated yet when they run)
    onArrowHoverChanged: {
        if (arrowHover && !open && !hovering_)
            Tray.noteDrawer("hoverAt");
        hovering_ = arrowHover || drawerHover;
        if (arrowHover && !open)
            hoverOpen.restart();
        else if (!arrowHover)
            hoverOpen.stop();
        followHover();
    }
    property bool hovering_: false
    onHoveringChanged: {
        if (!hovering && open)
            Tray.noteDrawer("leaveAt");
        hovering_ = arrowHover || drawerHover;
    }
    onDrawerHoverChanged: followHover()
    onHeldChanged: if (!held) followHover()
    function followHover(): void {
        if (arrowHover || drawerHover || heldNow())
            grace.stop();
        else if (open)
            grace.restart();
    }
    onOpenChanged: {
        if (open)
            measureRoom();                       // opened by IPC it stays open until the pointer comes and leaves
        animateDrawer();
    }
    onShownChanged: if (!shown && open) setOpen(false)

    // --- the room before the center block (FR-005, FR-040) ---------------------------------------------
    property real measured: 1e6
    function centerRight(): real {
        const kids = hud?.contentItem?.children ?? [];
        for (let i = 0; i < kids.length; i++) {
            const c = kids[i];
            if (c && c.barWidth !== undefined && c.visible !== false)
                return c.x + c.width;
        }
        return (hud?.width ?? 0) / 2;
    }
    // Measured with the drawer closed (or as it is now, minus its own width: what is left of it moves with it).
    function measureRoom(): void {
        if (!parent || !hud)
            return;
        // the arrow does not move while the drawer opens (the right block grows leftwards): its left edge is the limit
        const left = arrowItem.mapToItem(null, 0, 0).x - gap;
        const blockGap = Tokens.px(Tokens.space.barBlockGap, s);
        measured = Math.max(0, left - centerRight() - blockGap);
    }
    readonly property real drawerRoom: room >= 0 ? room : measured
    readonly property int fits: Math.max(0, Math.floor((drawerRoom + gap) / pitch))
    // the drawer's ids shown when open: the nearest the arrow first (the end of the id order)
    readonly property var fitting: Tray.drawer.length <= fits ? Tray.drawer : Tray.drawer.slice(Tray.drawer.length - fits)

    // --- the models, kept in step by id ---------------------------------------------------------------
    ListModel { id: drawerModel }
    ListModel { id: pinnedModel }
    function sync(model: ListModel, ids: var): void {
        for (let i = model.count - 1; i >= 0; i--)
            if (!ids.includes(model.get(i).itemId))
                model.remove(i);
        for (let i = 0; i < ids.length; i++) {
            let at = -1;
            for (let j = 0; j < model.count; j++)
                if (model.get(j).itemId === ids[i]) {
                    at = j;
                    break;
                }
            if (at < 0)
                model.insert(i, { itemId: ids[i] });
            else if (at !== i)
                model.move(at, i, 1);
        }
    }
    readonly property var drawerIds: fitting
    readonly property var pinnedIds: Tray.pinned
    onDrawerIdsChanged: sync(drawerModel, drawerIds)
    onPinnedIdsChanged: sync(pinnedModel, pinnedIds)
    Component.onCompleted: {
        sync(drawerModel, drawerIds);
        sync(pinnedModel, pinnedIds);
        if (forced >= 0)
            openT = open ? 1 : 0;
    }

    // --- the drawer's motion ------------------------------------------------------------------------------
    readonly property real fullDrawerW: drawerModel.count > 0 ? drawerModel.count * pitch : 0
    property real openT: 0
    Component.onDestruction: {
        if (forced < 0 && Tray.drawerScreen === screenName) {
            Tray.drawerOpen = false;
            Tray.drawerScreen = "";
        }
    }
    function animateDrawer(): void {
        if (forced >= 0) {
            openT = open ? 1 : 0;
            return;
        }
        Tray.noteDrawer(open ? "openAt" : "closeAt");
        drawerAnim.stop();
        drawerAnim.to = open ? 1 : 0;
        drawerAnim.duration = open ? Tokens.motion.drawerOpen : Tokens.motion.drawerClose;
        drawerAnim.easing.type = open ? Easing.OutCubic : Easing.InCubic;
        if (drawerAnim.duration <= 0)
            openT = drawerAnim.to;
        else
            drawerAnim.start();
    }
    NumberAnimation {
        id: drawerAnim
        target: root
        property: "openT"
    }
    onOpenTChanged: {
        if (forced >= 0)
            return;
        if (openT >= 1 && open)
            Tray.noteDrawer("doneAt");
        else if (openT <= 0 && !open)
            Tray.noteDrawer("closedAt");
    }

    visible: shown
    // the width with the drawer closed (the arrow and the pinned icons): what the bar's widthFit counts (FR-005)
    readonly property real closedWidth: shown ? arrowItem.width + (pinnedModel.count > 0 ? pinnedModel.count * pitch : 0) : 0
    implicitWidth: shown ? Math.round(drawerBox.width) + arrowItem.width + (pinnedModel.count > 0 ? gap + pinnedModel.count * pitch - gap : 0) : 0
    implicitHeight: shown ? Math.max(iconW, arrowH) : 0
    width: implicitWidth
    height: implicitHeight

    // The drawer: right-aligned icons in a box that grows to the left (clipped while it moves).
    Item {
        id: drawerBox
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(root.fullDrawerW * root.openT)
        height: root.iconW + Tokens.px(14, root.s)     // room for the attention mark under the icons
        clip: root.openT < 1
        visible: width > 0

        HoverHandler {
            onHoveredChanged: root.drawerHover = hovered
        }

        Repeater {
            model: drawerModel
            delegate: TrayIcon {
                id: dIcon
                required property int index
                required property string itemId
                trayId: itemId
                hud: root.hud
                // right-aligned: the last id sits by the arrow
                x: drawerBox.width - (drawerModel.count - index) * root.pitch
                y: Math.round((drawerBox.height - root.iconW) / 2)
                // staggered entry: the nearest the arrow first
                readonly property int fromArrow: drawerModel.count - 1 - index
                opacity: Tokens.instant ? 1 : Math.max(0, Math.min(1, (root.openT * Tokens.motion.drawerOpen - fromArrow * Tokens.motion.drawerStagger)
                                                                     / Math.max(1, Tokens.motion.drawerOpen - (drawerModel.count - 1) * Tokens.motion.drawerStagger)))
                onMenuRequested: id => root.openMenu(id, dIcon)
                onHoverChanged: (id, inside) => root.iconHover(id, inside, dIcon)
            }
        }
    }

    // The arrow: ◂ (closed) / ▸ (open); with the drawer closed it carries the attention mark (FR-030).
    Item {
        id: arrowItem
        x: drawerBox.width
        anchors.verticalCenter: parent.verticalCenter
        width: root.arrowW + root.gap
        height: root.iconW

        Shape {
            x: Math.round(root.gap / 2)
            y: Math.round((parent.height - root.arrowH) / 2)
            width: root.arrowW
            height: root.arrowH
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.hud ? root.hud.ink("ink") : Tokens.color.darkGray
                strokeWidth: -1
                // ◂ points left (closed: the drawer is there), ▸ right (open)
                startX: root.open ? 0 : root.arrowW
                startY: 0
                PathLine { x: root.open ? root.arrowW : 0; y: root.arrowH / 2 }
                PathLine { x: root.open ? 0 : root.arrowW; y: root.arrowH }
                PathLine { x: root.open ? 0 : root.arrowW; y: 0 }
            }
        }
        Rectangle {
            id: arrowMark
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height + Math.max(1, Tokens.px(3, root.s))
            width: Math.max(2, Tokens.px(6, root.s))
            height: width
            visible: Tray.attention && !root.open
            color: root.hud ? root.hud.ink("alert") : Tokens.color.alert
        }
        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -Tokens.px(8, root.s)
            anchors.bottomMargin: -Tokens.px(8, root.s)
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: root.arrowHover = containsMouse
            onClicked: Popups.toggle("tray", "arrow", root.screenName, root.anchorOf(arrowItem))
        }
    }

    // The pinned icons, right of the arrow.
    Row {
        id: pinnedRow
        x: arrowItem.x + arrowItem.width
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.gap
        Repeater {
            model: pinnedModel
            delegate: TrayIcon {
                id: pIcon
                required property string itemId
                trayId: itemId
                hud: root.hud
                onMenuRequested: id => root.openMenu(id, pIcon)
                onHoverChanged: (id, inside) => root.iconHover(id, inside, pIcon)
            }
        }
    }

    // --- the menu and the tip ---------------------------------------------------------------------------
    // { x, w } of an item in the screen's logical px (the bar's window is local to its screen)
    function anchorOf(item: Item): var {
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), w: Math.round(item.width) };
    }
    function openMenu(id: string, item: Item): void {
        tipTimer.stop();
        tipId = "";
        Popups.toggle("traymenu", "tray:" + id, screenName, anchorOf(item));
    }
    property string tipCandidate: ""
    property string tipId: ""
    property var tipData: ({ title: "", text: "" })
    property real tipHoverAt: 0                  // when the pointer reached the icon (the dump's `afterMs`)
    property Item tipItem: null
    function iconHover(id: string, inside: bool, item: Item): void {
        if (inside) {
            tipCandidate = id;
            tipItem = item;
            tipId = "";
            tipHoverAt = Date.now();
            tipTimer.restart();
        } else if (id === tipCandidate) {
            tipTimer.stop();
            tipCandidate = "";
            tipId = "";
        }
    }
    Timer {
        id: tipTimer
        interval: Tokens.motion.barTipDelay
        onTriggered: {
            if (root.tipCandidate === "" || !Tray.byId[root.tipCandidate] || Popups.kind !== "")
                return;
            root.tipData = Tray.tooltip(root.tipCandidate);     // FR-031: read now, never bound
            root.tipId = root.tipCandidate;
        }
    }
    readonly property bool tipShown: tipId !== "" && Popups.kind === "" && Tray.byId[tipId] !== undefined && tipItem !== null
    onTipShownChanged: Tray.tip = tipShown ? { id: tipId, title: tipData.title, text: tipData.text, screen: screenName, afterMs: Date.now() - tipHoverAt } : null
    Connections {
        target: Popups
        function onOpened(kind: string): void {
            tipTimer.stop();
            root.tipId = "";
        }
    }

    LazyLoader {
        active: root.tipShown

        PopupWindow {
            id: tip
            anchor.item: root.tipItem
            anchor.rect.x: (root.tipItem?.width ?? 0) / 2
            anchor.rect.y: (root.tipItem?.height ?? 0) + Tokens.px(16, root.s)
            anchor.edges: Edges.Top
            anchor.gravity: Edges.Bottom
            anchor.adjustment: PopupAdjustment.Slide
            implicitWidth: tipBox.width + Tokens.px(Tokens.shadow.boxX, root.s)
            implicitHeight: tipBox.height + Tokens.px(Tokens.shadow.boxY, root.s)
            color: "transparent"
            visible: true

            Rectangle {
                x: Tokens.px(Tokens.shadow.boxX, root.s)
                y: Tokens.px(Tokens.shadow.boxY, root.s)
                width: tipBox.width
                height: tipBox.height
                color: Tokens.color.boxShadow
            }
            Rectangle {
                id: tipBox
                readonly property int pad: Tokens.px(12, root.s)
                width: Math.min(Tokens.px(520, root.s), tipCol.implicitWidth) + 2 * pad
                height: tipCol.implicitHeight + 2 * pad
                color: Tokens.color.lightYellow
                Column {
                    id: tipCol
                    x: tipBox.pad
                    y: tipBox.pad
                    spacing: Tokens.px(4, root.s)
                    Label {
                        s: root.s
                        role: "small"
                        font.weight: Font.DemiBold
                        font.variableAxes: ({ "wght": Font.DemiBold })
                        width: Math.min(implicitWidth, Tokens.px(520, root.s))
                        elide: Text.ElideRight
                        text: root.tipData.title
                        color: Tokens.color.darkGray
                    }
                    Label {
                        s: root.s
                        role: "small"
                        visible: text !== ""
                        width: Math.min(implicitWidth, Tokens.px(520, root.s))
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: root.tipData.text
                        color: Tokens.color.darkGray
                    }
                }
            }
        }
    }

    // --- for `hud dump` -----------------------------------------------------------------------------------
    function boxOf(item: Item): var {
        if (!item || !item.visible)
            return null;
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }
    function arrowBox(): var {
        return shown ? boxOf(arrowItem) : null;
    }
    function shownIds(): var {
        return open ? drawerIds.slice() : [];
    }
    function findDelegate(id: string): var {
        for (let i = 0; i < drawerBox.children.length; i++) {
            const c = drawerBox.children[i];
            if (c && c.itemId === id)
                return open && c.opacity > 0 ? c : null;
        }
        for (let i = 0; i < pinnedRow.children.length; i++) {
            const c = pinnedRow.children[i];
            if (c && c.itemId === id)
                return c;
        }
        return null;
    }
    function boxOfItem(id: string): var {
        return shown ? boxOf(findDelegate(id)) : null;
    }
    function drawnOf(id: string): string {
        const d = findDelegate(id);
        return d ? d.drawn : "";
    }
    function tipDump(): var {
        return tipShown ? { id: tipId, title: tipData.title, text: tipData.text } : null;
    }
}
