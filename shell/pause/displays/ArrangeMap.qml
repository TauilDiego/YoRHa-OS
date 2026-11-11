pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "../../ds"
import "../../ds/primitives"
import "../../strings"
import "arrange.js" as Arrange

// The DISPLAYS map (spec 018, FR-003, FR-004, FR-014, FR-067): dotted paper with a card per screen in
// the draft's arrangement (ScreenCard), the screens that are off in an OFF area at the bottom, a
// mirror dashed over its source; a message plate at the top (the game's system messages) and, under
// the map, the key plate of the game's Map Mode (M Move, R Rotate, S Swap, I Identify, A Apply, Z Undo,
// and N CHANGES NOT APPLIED on the right), as the approved prototype.
// Arrangement in logical px → map px by one factor `f`, at most 0.2 game px per logical px, the
// arrangement centered; `f` stays put while a card is dragged (the card follows the pointer 1:1,
// and the slot it would go to glides under it as a dashed outline). The page owns every change: the
// map only asks (selectRequested, dropRequested, optionsRequested, keyRequested).
Item {
    id: root

    property real s: 1
    property real dpr: 1
    property var screens: []                      // Arrange.effective of every screen (the draft on top)
    property string selectedId: ""
    property string mainId: ""
    property string focusMode: "list"             // "list" | "options" | "move"
    property int motionMs: Tokens.motion.map
    property var message: null                    // { kind: "info"|"ok"|"warn"|"error"|"busy", text }
    property string movingLabel: ""               // "Moving eDP-1" in move mode
    property int dirty: 0
    property bool interactive: true

    signal selectRequested(string id)
    signal dropRequested(string id, int x, int y)
    signal optionsRequested(string id)
    signal keyRequested(string key)

    function u(v: real): real {
        return v * s;
    }
    readonly property real hl: Tokens.vline(Tokens.line(2, s), dpr)

    // --- the problems the plate shows (FR-014) -------------------------------------------------------
    readonly property var problems: Arrange.problems(screens)

    // --- geometry --------------------------------------------------------------------------------------
    readonly property int plateH: Math.round(u(56))
    readonly property int plateGap: Math.round(u(16))
    readonly property real paneW: width
    readonly property real paneH: Math.max(1, height - plateH - plateGap)
    readonly property var offs: screens.filter(e => !e.enabled)
    readonly property real parkH: offs.length ? u(110) : 0
    property var drag: null                       // { id, px, py, ox, oy, lx, ly, moved, slot }
    property var frozenFit: null
    readonly property var fit: {
        if (drag && drag.moved && frozenFit)
            return frozenFit;
        const L = screens.filter(Arrange.inLayout);
        const pad = u(70);
        const bx = L.length ? Math.min(...L.map(e => e.x)) : 0, by = L.length ? Math.min(...L.map(e => e.y)) : 0;
        const bw = L.length ? Math.max(...L.map(e => e.x + e.lw)) - bx : 1, bh = L.length ? Math.max(...L.map(e => e.y + e.lh)) - by : 1;
        const f = Math.max(0.01, Math.min((paneW - 2 * pad) / Math.max(1, bw), (paneH - 2 * pad - parkH) / Math.max(1, bh), 0.2 * s));
        return { f: f, ox: (paneW - bw * f) / 2 - bx * f, oy: (paneH - parkH - bh * f) / 2 - by * f + u(14) };
    }
    // Each card's place (map px) and kind.
    readonly property var cards: {
        const out = {}, F = fit;
        let k = 0;
        for (const e of screens) {
            if (!e.enabled) {
                out[e.id] = { kind: "off", rect: { x: u(120 + k * 250), y: paneH - parkH + u(26), w: u(220), h: u(70) } };
                k++;
            } else if (e.mirror) {
                const src = Arrange.byId(screens, e.mirror);
                const r = src ? { x: src.x + src.lw * 0.36, y: src.y + src.lh * 0.36, w: src.lw * 0.6, h: src.lh * 0.6 } : { x: e.x, y: e.y, w: e.lw, h: e.lh };
                out[e.id] = { kind: "mirror", rect: { x: r.x * F.f + F.ox, y: r.y * F.f + F.oy, w: r.w * F.f, h: r.h * F.f } };
            } else {
                let x = e.x, y = e.y;
                if (drag && drag.moved && drag.id === e.id) {
                    x = drag.lx;
                    y = drag.ly;
                }
                out[e.id] = { kind: "placed", rect: { x: x * F.f + F.ox, y: y * F.f + F.oy, w: e.lw * F.f, h: e.lh * F.f } };
            }
        }
        return out;
    }
    function cardText(e: var): var {
        const D = Strings.displays;
        const tags = [];
        if (e.id === mainId && Arrange.inLayout(e))
            tags.push({ text: D.markMain, outline: false });
        if ((e.transform & 3) !== 0)
            tags.push({ text: D.rotationMark.arg(D.orientations[e.transform & 3]), outline: false });
        if (e.fileRule)
            tags.push({ text: D.markConfig, outline: true });
        const src = e.mirror ? Arrange.byId(screens, e.mirror) : null;
        const segs = !e.enabled ? [D.cardOff] : e.mirror ? [D.mirrorOf.arg(src ? src.name : e.mirror)]
                   : [D.sizeValue.arg(e.mode.w).arg(e.mode.h).replace(/ /g, ""), D.hzValue.arg(Arrange.fmtHz(e.mode.hz)),
                      D.scaleValue.arg(Arrange.fmtScale(e.scale))];
        return { tags: tags, segs: segs, pos: Arrange.inLayout(e) ? D.position.arg(e.x).arg(e.y) : "" };
    }

    // The cards stay the same items while the screens change (their motion needs it): the Repeater's
    // model is the ids, which only change when a screen comes or goes.
    readonly property string idKey: screens.map(e => e.id).join("\n")
    function cardAt(id: string): var {
        for (let i = 0; i < cardRepeater.count; i++) {
            const c = cardRepeater.itemAt(i);
            if (c && c.sid === id)
                return c;
        }
        return null;
    }

    // --- the fonts the cards measure with ---------------------------------------------------------------
    component Metric: FontMetrics {
        property real px: 16
        property int weight: 500
        property real ls: 0
        font.family: Tokens.type.body
        font.pixelSize: Math.max(1, Math.round(px * root.s))
        font.weight: weight
        font.variableAxes: ({ "wght": weight })
        font.letterSpacing: ls * root.s
        font.features: ({ "tnum": 1 })
    }
    readonly property var metrics: ({
        full: { name: mFullName, model: mFullModel, tm: mFullTm, tag: mFullTag, pos: mPos },
        compact: { name: mCompName, model: mCompModel, tm: mCompTm, tag: mCompTag, pos: mPos },
        mini: { name: mMiniName, model: mMiniModel, tm: mMiniTm, tag: mMiniTag, pos: mPos }
    })
    Metric { id: mFullName; px: 25; weight: 700; ls: 1.5 }
    Metric { id: mFullModel; px: 17; ls: 1 }
    Metric { id: mFullTm; px: 16; ls: 1 }
    Metric { id: mFullTag; px: 12.5; weight: 600; ls: 1 }
    Metric { id: mCompName; px: 19; weight: 700; ls: 1 }
    Metric { id: mCompModel; px: 14; ls: 0.5 }
    Metric { id: mCompTm; px: 13.5; ls: 0.5 }
    Metric { id: mCompTag; px: 11; weight: 600; ls: 0.5 }
    Metric { id: mMiniName; px: 15; weight: 700; ls: 0.5 }
    Metric { id: mMiniModel; px: 11.5; ls: 0.2 }
    Metric { id: mMiniTm; px: 11.5; ls: 0.2 }
    Metric { id: mMiniTag; px: 9.5; weight: 600; ls: 0.2 }
    Metric { id: mPos; px: 13 }
    // A font change (the variable font loading) lays the cards out again.
    property int fontEpoch: 0
    function measure(face: string, role: string, text: string): real {
        void fontEpoch;
        const m = metrics[face]?.[role] ?? mPos;
        return Math.ceil(m.advanceWidth(text));        // letter spacing included (checked: cards report overflow)
    }

    // --- the pane: dotted paper, inset rule ---------------------------------------------------------------
    Item {
        id: pane
        width: root.paneW
        height: root.paneH
        clip: true

        // The paper's dots, every 40 game px.
        Repeater {
            // Never negative: before the page is laid out its width can be (a "Model size of -12" warning at start).
            model: Math.max(0, Math.ceil(pane.width / root.u(40))) * Math.max(0, Math.ceil(pane.height / root.u(40)))
            Rectangle {
                required property int index
                readonly property int cols: Math.ceil(pane.width / root.u(40))
                width: Math.max(2, Math.round(root.u(3.2)))
                height: width
                radius: width / 2
                x: Math.round((index % cols) * root.u(40) + root.u(20) - width / 2)
                y: Math.round(Math.floor(index / cols) * root.u(40) + root.u(20) - width / 2)
                color: Qt.rgba(Tokens.color.darkGray.r, Tokens.color.darkGray.g, Tokens.color.darkGray.b, 0.28)
            }
        }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: root.hl
            border.color: Tokens.color.mediumGray
        }

        Label {
            visible: root.offs.length > 0
            x: Math.round(root.u(22))
            y: Math.round(root.paneH - root.parkH + root.u(4))
            s: root.s
            role: "small"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            font.letterSpacing: Math.round(3 * root.s)
            text: Strings.displays.offArea
        }

        // The slot a dragged card would go to: appears where it is, then glides between slots.
        Shape {
            id: ghost
            readonly property var slot: root.drag && root.drag.moved ? root.drag.slot : null
            readonly property var e: root.drag ? Arrange.byId(root.screens, root.drag.id) : null
            property bool shownOnce: false
            visible: slot !== null && e !== null
            onVisibleChanged: if (!visible) shownOnce = false
            x: slot ? slot.x * root.fit.f + root.fit.ox : 0
            y: slot ? slot.y * root.fit.f + root.fit.oy : 0
            width: e ? e.lw * root.fit.f : 0
            height: e ? e.lh * root.fit.f : 0
            z: 2
            Behavior on x { enabled: ghost.shownOnce && root.motionMs > 0; NumberAnimation { duration: root.motionMs; easing.type: Easing.OutQuad } }
            Behavior on y { enabled: ghost.shownOnce && root.motionMs > 0; NumberAnimation { duration: root.motionMs; easing.type: Easing.OutQuad } }
            onXChanged: if (visible) Qt.callLater(() => ghost.shownOnce = true)
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                readonly property real w: root.hl * 1.5
                strokeColor: Tokens.color.darkGray
                strokeWidth: w
                strokeStyle: ShapePath.DashLine
                dashPattern: [3, 2]
                fillColor: "transparent"
                startX: 0; startY: 0
                PathLine { x: ghost.width; y: 0 }
                PathLine { x: ghost.width; y: ghost.height }
                PathLine { x: 0; y: ghost.height }
                PathLine { x: 0; y: 0 }
            }
        }

        Repeater {
            id: cardRepeater
            model: root.idKey === "" ? [] : root.idKey.split("\n")
            ScreenCard {
                id: card
                required property string modelData
                readonly property string sid: modelData
                readonly property var e: Arrange.byId(root.screens, sid)
                readonly property var info: root.cards[sid] ?? { kind: "placed", rect: { x: 0, y: 0, w: 10, h: 10 } }
                readonly property var txt: e ? root.cardText(e) : { tags: [], segs: [], pos: "" }
                s: root.s
                dpr: root.dpr
                target: info.rect
                kind: info.kind
                number: e?.number ?? 0
                port: e?.name ?? ""
                model: e?.label ?? ""
                segs: txt.segs
                tags: txt.tags
                pos: txt.pos
                selected: sid === root.selectedId
                bad: root.problems.bad[sid] === true
                dragging: root.drag !== null && root.drag.moved && root.drag.id === sid
                focusMode: root.focusMode
                motionMs: root.motionMs
                measure: (face, role, text) => root.measure(face, role, text)
            }
        }

        // The pointer: press selects; a drag (5 px) moves a card 1:1; release drops it in the slot.
        MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            acceptedButtons: Qt.LeftButton
            z: 5
            function cardUnder(x: real, y: real): var {
                let best = null;
                for (let i = 0; i < cardRepeater.count; i++) {
                    const c = cardRepeater.itemAt(i);
                    if (c && x >= c.x && x < c.x + c.width && y >= c.y && y < c.y + c.height && (!best || c.z >= best.z))
                        best = c;
                }
                return best;
            }
            onPressed: mouse => {
                const c = cardUnder(mouse.x, mouse.y);
                if (!c)
                    return;
                root.selectRequested(c.sid);
                if (c.kind !== "placed" || root.screens.filter(Arrange.inLayout).length < 2)
                    return;
                root.frozenFit = root.fit;
                root.drag = { id: c.sid, px: mouse.x, py: mouse.y, ox: c.e.x, oy: c.e.y, lx: c.e.x, ly: c.e.y, moved: false, slot: null };
            }
            onPositionChanged: mouse => {
                const d = root.drag;
                if (!d)
                    return;
                if (!d.moved && Math.hypot(mouse.x - d.px, mouse.y - d.py) < root.u(5))
                    return;
                const f = root.frozenFit.f;
                const lx = Math.round(d.ox + (mouse.x - d.px) / f), ly = Math.round(d.oy + (mouse.y - d.py) / f);
                const list = root.screens;
                const i = Arrange.indexOfId(list, d.id);
                root.drag = Object.assign({}, d, { moved: true, lx: lx, ly: ly, slot: Arrange.nearestSlot(list, i, lx, ly) });
            }
            onReleased: {
                const d = root.drag;
                root.drag = null;
                root.frozenFit = null;
                if (d && d.moved && d.slot)
                    root.dropRequested(d.id, d.slot.x, d.slot.y);
            }
            onCanceled: {
                root.drag = null;
                root.frozenFit = null;
            }
            onDoubleClicked: mouse => {
                const c = cardUnder(mouse.x, mouse.y);
                if (c)
                    root.optionsRequested(c.sid);
            }
        }

        // The message plate (the game's system messages), at the map's top left.
        Item {
            id: msg
            visible: root.message !== null && String(root.message.text ?? "") !== ""
            x: Math.round(root.u(18))
            y: Math.round(root.u(16))
            z: 6
            readonly property real maxW: Math.min(root.u(820), pane.width - root.u(36))
            width: Math.min(maxW, msgText.implicitWidth + Math.round(root.u(30 + 18)))
            height: msgText.height + Math.round(root.u(22))
            Rectangle {
                x: Math.round(root.u(3))
                y: Math.round(root.u(3))
                width: parent.width
                height: parent.height
                color: Qt.rgba(30 / 255, 29 / 255, 25 / 255, 0.3)
            }
            Rectangle { anchors.fill: parent; color: Tokens.color.darkGray }
            Rectangle {
                width: Math.round(root.u(12))
                height: parent.height
                color: root.message && (root.message.kind === "warn" || root.message.kind === "error") ? Tokens.color.alert : Tokens.color.lightYellow
            }
            Text {
                id: msgText
                x: Math.round(root.u(30))
                y: Math.round(root.u(11))
                width: Math.min(implicitWidth, msg.maxW - Math.round(root.u(48)))
                wrapMode: Text.Wrap
                text: root.message ? String(root.message.text ?? "") : ""
                color: Tokens.color.lightYellow
                font.family: Tokens.type.body
                font.pixelSize: Math.max(1, Math.round(root.u(19)))
                font.weight: Font.Medium
                font.variableAxes: ({ "wght": Font.Medium })
                font.letterSpacing: root.s
                lineHeightMode: Text.FixedHeight
                lineHeight: Math.round(root.u(19 * 1.35))
                renderType: Text.NativeRendering
            }
        }
    }

    // --- the key plate (the game's Map Mode footer) ----------------------------------------------------
    readonly property var plateKeys: {
        const D = Strings.displays;
        if (focusMode === "move")
            return [{ key: D.keyArrows, label: D.place }, { key: Strings.settings.keyEnter, label: D.drop }, { key: Strings.settings.keyEsc, label: D.cancel }];
        return [{ key: D.keyMove, label: D.move }, { key: D.keyRotate, label: D.rotate }, { key: D.keySwap, label: D.swap },
                { key: D.keyIdentify, label: D.identify }, { key: D.keyApply, label: D.apply }, { key: D.keyUndo, label: D.undo }];
    }
    readonly property var pend: {
        const D = Strings.displays;
        if (problems.overlap)
            return { text: D.overlapPlate, kind: "alert" };
        if (problems.alone.length) {
            const e = Arrange.byId(screens, problems.alone[0]);
            return { text: D.notTouching.arg(e ? e.name : problems.alone[0]), kind: "alert" };
        }
        if (dirty > 0)
            return { text: (dirty === 1 ? D.oneNotApplied : D.manyNotApplied).arg(dirty), kind: "ink" };
        return { text: D.applied, kind: "plain" };
    }
    Item {
        id: plate
        y: root.paneH + root.plateGap
        width: root.width
        height: root.plateH
        Rectangle {
            x: Math.round(root.u(3))
            y: Math.round(root.u(3))
            width: parent.width
            height: parent.height
            color: Tokens.color.boxShadow
        }
        Rectangle { anchors.fill: parent; color: Tokens.color.lightYellow }
        Rectangle { width: Math.round(root.u(5)); height: parent.height; color: Tokens.color.darkGray }
        Rectangle { x: Math.round(root.u(8)); width: Math.round(root.u(3)); height: parent.height; color: Tokens.color.darkGray }
        Rectangle {
            x: parent.width - Math.round(root.u(16))
            y: parent.height - Math.round(root.u(16))
            width: Math.round(root.u(10))
            height: width
            color: Tokens.color.darkGray
        }
        Item {
            id: plateClip
            x: Math.round(root.u(26))
            width: parent.width - x - Math.round(root.u(22))
            height: parent.height
            clip: true
            Row {
                id: plateRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(root.u(12))
                Text {
                    visible: root.focusMode === "move"
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.movingLabel
                    color: Tokens.color.darkGray
                    font.family: Tokens.type.body
                    font.pixelSize: Math.max(1, Math.round(root.u(19)))
                    font.weight: Font.Medium
                    font.variableAxes: ({ "wght": Font.Medium })
                    font.letterSpacing: root.u(1.5)
                    renderType: Text.NativeRendering
                }
                Repeater {
                    model: root.plateKeys
                    Item {
                        id: pk
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        width: pkRow.implicitWidth
                        height: pkRow.implicitHeight
                        Row {
                            id: pkRow
                            spacing: Math.round(root.u(7))
                            Rectangle {
                                width: Math.max(Math.round(root.u(28)), pkKey.implicitWidth + Math.round(root.u(12)))
                                height: Math.round(root.u(26))
                                color: Tokens.color.darkGray
                                Text {
                                    id: pkKey
                                    anchors.centerIn: parent
                                    text: String(pk.modelData.key)
                                    color: Tokens.color.lightYellow
                                    font.family: Tokens.type.body
                                    font.pixelSize: Math.max(1, Math.round(root.u(15)))
                                    font.weight: Font.DemiBold
                                    font.variableAxes: ({ "wght": Font.DemiBold })
                                    renderType: Text.NativeRendering
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: String(pk.modelData.label)
                                color: Tokens.color.darkGray
                                font.family: Tokens.type.body
                                font.pixelSize: Math.max(1, Math.round(root.u(16)))
                                font.weight: Font.Medium
                                font.variableAxes: ({ "wght": Font.Medium })
                                font.letterSpacing: root.u(0.5)
                                renderType: Text.NativeRendering
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.keyRequested(String(pk.modelData.key))
                        }
                    }
                }
            }
            // N CHANGES NOT APPLIED, on the right (an ink plate; alert for an overlap).
            Rectangle {
                id: pendBox
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: pendText.implicitWidth + (root.pend.kind === "plain" ? 0 : Math.round(root.u(20)))
                height: pendText.implicitHeight + Math.round(root.u(12))
                color: root.pend.kind === "alert" ? Tokens.color.alert : root.pend.kind === "ink" ? Tokens.color.darkGray : "transparent"
                Text {
                    id: pendText
                    anchors.centerIn: parent
                    text: root.pend.text
                    color: root.pend.kind === "plain" ? Tokens.color.darkGray : Tokens.color.lightYellow
                    font.family: Tokens.type.body
                    font.pixelSize: Math.max(1, Math.round(root.u(14.5)))
                    font.weight: Font.DemiBold
                    font.variableAxes: ({ "wght": Font.DemiBold })
                    font.letterSpacing: root.u(0.5)
                    font.features: ({ "tnum": 1 })
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    // --- for `displays dump` (geometry, lost) ---------------------------------------------------------------
    function rectOf(item: Item): var {
        if (!item)
            return null;
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }
    function cardsGeometry(): var {
        const out = [];
        for (let i = 0; i < cardRepeater.count; i++) {
            const c = cardRepeater.itemAt(i);
            if (!c)
                continue;
            const r = rectOf(c), p = c.parts();
            out.push({ id: c.sid, port: c.port, number: c.number, kind: c.kind, selected: c.selected, rect: r,
                       target: { x: Math.round(c.target.x), y: Math.round(c.target.y), w: Math.round(c.target.w), h: Math.round(c.target.h) },
                       header: p.band > 0 ? { x: r.x, y: r.y, w: r.w, h: p.band } : null, numberTab: p.tab, pos: p.pos, content: p.content,
                       brackets: p.brackets, face: p.face, lost: c.lost, overflow: p.texts, tags: c.tags.map(t => t.text), segs: c.segs,
                       position: c.pos, dashed: c.kind !== "placed", bad: c.bad });
        }
        return out;
    }
    function ghostGeometry(): var {
        return ghost.visible ? rectOf(ghost) : null;
    }
    function plateGeometry(): var {
        const rowW = Math.round(plateRow.implicitWidth), room = Math.round(plateClip.width - pendBox.width - root.u(12));
        return { rect: rectOf(plate), keys: rowW, pend: rectOf(pendBox), pendText: root.pend.text, room: room,
                 cut: rowW > room || pendText.implicitWidth > pendBox.width + 1 };
    }
    function messageGeometry(): var {
        return msg.visible ? { rect: rectOf(msg), lines: Math.round(msgText.height / Math.max(1, msgText.lineHeight)), cut: msgText.implicitWidth > msg.maxW } : null;
    }
    readonly property Item paneItem: pane
}
