pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "../../ds"
import "arrange.js" as Arrange

// One screen on the DISPLAYS map (spec 018, FR-003, FR-065, FR-066): a paper card with an ink header
// band, the number in a tab on the band, the position (logical px) in the band's corner, and the
// name, model, mode and marks (MAIN, the rotation, CONFIG) under it, as the approved prototype
// (1794017700-da09). A screen that is off sits in the OFF area, one that mirrors sits on its source;
// both dashed, without band nor shadow.
// The motion is the prototype's: the card's box goes to its new place and size over `motionMs`
// (280 ms, ease-out) as separate layers (shadow, paper, band, the selection's edges, the corner with
// the position, the brackets), each following its edge; the text is laid out once for the final
// size and only clipped by the moving box, and when that layout changes the old text fades out and
// the new fades in (no re-wrapping per frame). Selected (`current`), the brackets slide in from the
// card's sides and push the text, the number tab and the position inward; the bars take the card's
// whole height under the band. With `motionMs` 0 (Reduce motion, fixtures) it all jumps.
// The parent (ArrangeMap) places it (`target`, map px) and gives the texts; the layout comes from
// Arrange.cardLayout with the map's FontMetrics (`measure`).
Item {
    id: root

    property real s: 1
    property real dpr: 1
    property var target: ({ x: 0, y: 0, w: 10, h: 10 })
    property string kind: "placed"                // "placed" | "mirror" | "off"
    property int number: 1
    property string port: ""
    property string model: ""
    property var segs: []
    property var tags: []                         // [{ text, outline }]
    property string pos: ""
    property bool selected: false
    property bool bad: false
    property bool dragging: false
    property string focusMode: "list"             // "list" | "options" | "move": brackets dim unless moving
    property int motionMs: Tokens.motion.map
    property var measure: null

    readonly property bool placed: kind === "placed"
    readonly property bool current: selected && placed
    readonly property bool animate: motionMs > 0 && !dragging
    readonly property var lay: measure ? Arrange.cardLayout({
        id: port, short: model, segs: segs, tags: tags.map(t => t.text), pos: pos,
        w: target.w, h: target.h, placed: placed
    }, s, measure) : null

    function u(v: real): real {
        return v * s;
    }
    readonly property real hl: Tokens.vline(Tokens.line(2, s), dpr)
    readonly property color ink: Tokens.color.darkGray
    readonly property color paper: Tokens.color.lightYellow
    readonly property color textColor: kind === "off" ? Tokens.color.mediumGray : ink
    readonly property var easing: [0, 0, 0.58, 1, 1, 1]     // CSS ease-out

    // --- the box, moving and resizing as one (FR-066) ---------------------------------------------
    property bool placedOnce: false
    property real ax: target.x
    property real ay: target.y
    property real aw: target.w
    property real ah: target.h
    Behavior on ax { enabled: root.animate && root.placedOnce; NumberAnimation { duration: root.motionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: root.easing } }
    Behavior on ay { enabled: root.animate && root.placedOnce; NumberAnimation { duration: root.motionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: root.easing } }
    Behavior on aw { enabled: root.animate && root.placedOnce; NumberAnimation { duration: root.motionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: root.easing } }
    Behavior on ah { enabled: root.animate && root.placedOnce; NumberAnimation { duration: root.motionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: root.easing } }
    Component.onCompleted: placedOnce = true

    x: Math.round(ax)
    y: Math.round(ay)
    width: Math.round(aw)
    height: Math.round(ah)
    z: dragging ? 3 : kind === "mirror" ? 2 : current ? 1 : 0
    opacity: dragging ? 0.9 : 1

    // --- the text: laid out for the final size; a new layout fades in over the old one -------------
    property var shownLay: null
    property var oldLay: null
    property real newLevel: 1
    property real oldLevel: 0
    // One update can change the layout twice (the size, then the marks): the changes of one turn of
    // the event loop become one swap, from the layout shown before them.
    property var swapFrom: null
    onLayChanged: {
        if (!lay)
            return;
        // no previous text, or no motion (Reduce motion, fixtures): at once, in this same frame
        if (!shownLay || !animate) {
            swapAnim.stop();
            swapFrom = null;
            oldLay = null;
            oldLevel = 0;
            newLevel = 1;
            shownLay = lay;
            return;
        }
        if (swapFrom === null)
            swapFrom = shownLay;
        Qt.callLater(root.settleLay);
    }
    function settleLay(): void {
        const was = swapFrom;
        swapFrom = null;
        if (!lay)
            return;
        if (!was || was.key === lay.key || !animate) {
            swapAnim.stop();
            oldLay = null;
            oldLevel = 0;
            newLevel = 1;
            shownLay = lay;
            return;
        }
        swapAnim.stop();
        oldLay = was;
        oldLevel = 1;                             // set before the next frame: the new text never flashes
        newLevel = 0;
        shownLay = lay;
        swapAnim.start();
    }
    ParallelAnimation {
        id: swapAnim
        NumberAnimation { target: root; property: "oldLevel"; to: 0; duration: Math.round(root.motionMs * 110 / 280); easing.type: Easing.OutQuad }
        SequentialAnimation {
            PauseAnimation { duration: Math.round(root.motionMs * 0.4) }
            NumberAnimation { target: root; property: "newLevel"; to: 1; duration: Math.round(root.motionMs * 0.6); easing.type: Easing.OutQuad }
        }
        onFinished: root.oldLay = null
    }

    // How far the selection pushes things (FR-065), animated with the same time.
    property real pushed: current ? 1 : 0
    Behavior on pushed { enabled: root.motionMs > 0; NumberAnimation { duration: root.motionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: root.easing } }

    // --- layers ------------------------------------------------------------------------------------
    Rectangle {                                   // the hard shadow
        x: Math.round(root.u(3))
        y: Math.round(root.u(3))
        width: root.width
        height: root.height
        visible: root.placed
        color: Tokens.color.boxShadow
    }
    Rectangle {                                   // the paper
        anchors.fill: parent
        // a mirror sits over its source's text: paper under it keeps both legible (FR-003)
        color: root.kind === "off" ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.12) : root.paper
    }
    Rectangle {                                   // the ink band
        width: parent.width
        height: Math.round(root.u(30))
        visible: root.placed
        color: root.ink
    }
    // The selected card's edges: 4 px of ink just outside the box; an overlap's, alert, inside.
    Item {
        id: edges
        anchors.fill: parent
        visible: root.placed
        readonly property real ew: root.bad ? 2 * root.hl : root.selected ? 2 * root.hl : 0
        readonly property real eo: root.bad ? 0 : ew
        readonly property color col: root.bad ? Tokens.color.alert : root.ink
        Rectangle { x: -edges.eo; y: -edges.eo; width: parent.width + 2 * edges.eo; height: edges.ew; color: edges.col }
        Rectangle { x: -edges.eo; y: parent.height + edges.eo - edges.ew; width: parent.width + 2 * edges.eo; height: edges.ew; color: edges.col }
        Rectangle { x: -edges.eo; y: 0; width: edges.ew; height: parent.height; color: edges.col }
        Rectangle { x: parent.width + edges.eo - edges.ew; y: 0; width: edges.ew; height: parent.height; color: edges.col }
    }
    // Off and mirror: a dashed outline in the secondary ink.
    Shape {
        anchors.fill: parent
        visible: !root.placed
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Tokens.color.mediumGray
            strokeWidth: root.hl
            strokeStyle: ShapePath.DashLine
            dashPattern: [3, 2]
            fillColor: "transparent"
            startX: root.hl / 2
            startY: root.hl / 2
            PathLine { x: root.width - root.hl / 2; y: root.hl / 2 }
            PathLine { x: root.width - root.hl / 2; y: root.height - root.hl / 2 }
            PathLine { x: root.hl / 2; y: root.height - root.hl / 2 }
            PathLine { x: root.hl / 2; y: root.hl / 2 }
        }
    }

    // --- the content, clipped to the moving box -----------------------------------------------------
    Item {
        id: content
        anchors.fill: parent
        clip: true

        // The number's tab on the band (light paper, ink number), slid inward when selected.
        Rectangle {
            id: tab
            readonly property real rest: root.shownLay ? root.shownLay.tabRest : 0
            readonly property real sel: root.shownLay ? root.shownLay.tabSel : 0
            x: Math.round(rest + (sel - rest) * root.pushed)
            y: root.placed ? 0 : Math.round(root.u(12))
            width: Math.max(Math.round(root.shownLay ? root.shownLay.tabW : root.u(30)), num.implicitWidth + Math.round(root.u(root.shownLay && root.shownLay.wee ? 0 : 12)))
            height: Math.round(root.u(30))
            color: root.placed ? root.paper : root.ink
            Text {
                id: num
                anchors.centerIn: parent
                text: String(root.number)
                color: root.placed ? root.ink : root.paper
                font.family: Tokens.type.body
                font.pixelSize: Math.max(1, Math.round(root.u(24)))
                font.weight: Font.Bold
                font.variableAxes: ({ "wght": Font.Bold })
                renderType: Text.NativeRendering
            }
        }

        Block {
            card: root
            lay: root.oldLay
            level: root.oldLevel
            visible: root.oldLay !== null
        }
        Block {
            id: block
            card: root
            lay: root.shownLay
            level: root.newLevel
        }
    }

    // The position in the band's corner (light on ink, 4.5:1, US9.6), following the right edge.
    Text {
        id: posText
        visible: root.placed && !!root.shownLay && root.shownLay.corner
        x: root.width - Math.round(root.shownLay ? root.shownLay.posRight : 0) - implicitWidth
           + Math.round((root.shownLay ? root.shownLay.posShift : 0) * root.pushed)
        y: Math.round((root.u(30) - implicitHeight) / 2)
        text: root.pos
        color: root.paper
        font.family: Tokens.type.body
        font.pixelSize: Math.max(1, Math.round(root.u(13)))
        font.weight: Font.Medium
        font.variableAxes: ({ "wght": Font.Medium })
        font.features: ({ "tnum": 1 })
        renderType: Text.NativeRendering
    }

    // --- the brackets: the game's map cursor, two bars with dots at their tips (FR-065) -------------
    Item {
        id: ret
        anchors.fill: parent
        clip: true
        visible: root.placed
        readonly property real ri: Math.round(root.u(root.shownLay && root.shownLay.nodots ? 2 : 7))
        readonly property real rt: Math.round(root.target.h > root.u(60) ? root.u(36) : root.u(8))
        readonly property real bot: Math.round(root.u(8))
        readonly property real slide: (1 - root.pushed) * root.u(36)
        readonly property color barColor: root.focusMode === "move" ? Tokens.color.alert : root.ink
        opacity: (root.current ? 1 : 0) * (root.focusMode === "move" ? 1 : 0.45)
        Behavior on opacity { enabled: root.motionMs > 0; NumberAnimation { duration: root.motionMs } }
        readonly property real dotLevel: root.shownLay && root.shownLay.nodots ? 0 : dotsShown
        property real dotsShown: root.current ? 1 : 0
        Behavior on dotsShown {
            enabled: root.motionMs > 0 && root.current
            SequentialAnimation {
                PauseAnimation { duration: root.motionMs }
                NumberAnimation { duration: root.motionMs }
            }
        }

        Rectangle {                               // left bar
            x: ret.ri - ret.slide
            y: ret.rt
            width: Math.round(root.u(7))
            height: Math.max(0, root.height - ret.rt - ret.bot)
            color: ret.barColor
        }
        Rectangle {                               // right bar
            x: root.width - ret.ri - width + ret.slide
            y: ret.rt
            width: Math.round(root.u(7))
            height: Math.max(0, root.height - ret.rt - ret.bot)
            color: ret.barColor
        }
        Repeater {
            model: 4
            Rectangle {
                required property int index
                readonly property bool onLeft: index % 2 === 0
                readonly property bool onTop: index < 2
                width: Math.round(root.u(9))
                height: width
                radius: width / 2
                color: root.ink
                opacity: ret.dotLevel
                x: onLeft ? ret.ri + Math.round(root.u(14)) - ret.slide : root.width - ret.ri - Math.round(root.u(14)) - width + ret.slide
                y: onTop ? ret.rt : root.height - ret.bot - height
            }
        }
    }

    // What the layout lost, for `displays dump` (US9.2: empty).
    readonly property var lost: shownLay ? shownLay.lost : []
    // The rects the dump checks (US9.1): the content block and the brackets, in this card's px.
    function parts(): var {
        const L = shownLay;
        return {
            content: L ? { x: Math.round(L.x + L.shift * pushed), y: Math.round(L.top), w: Math.round(L.col), h: Math.round(L.height) } : null,
            brackets: current ? { left: Math.round(ret.ri), right: Math.round(width - ret.ri), top: Math.round(ret.rt), bottom: Math.round(height - ret.bot),
                                  barW: Math.round(u(7)), barH: Math.round(height - ret.rt - ret.bot) } : null,
            band: placed ? Math.round(u(30)) : 0,
            tab: { x: Math.round(tab.x), w: Math.round(tab.width) },
            pos: posText.visible ? { x: Math.round(posText.x), w: Math.round(posText.implicitWidth), y: Math.round(posText.y), h: Math.round(posText.implicitHeight) } : null,
            face: L ? L.face : "",
            texts: block.overflow()
        };
    }

    // The text block of one layout: the name (and the model beside it when it fits), the model's
    // lines, the mode's lines, the marks, the position when it isn't in the corner. (Inline
    // components don't see this file's ids: the card comes in `card`.)
    component Block: Item {
        id: blk
        property var card: null       // this file's root (var: qmllint can't see its members through Item)
        property var lay: null
        property real level: 1
        readonly property var fc: lay ? Arrange.FACES[lay.face] : Arrange.FACES.full
        readonly property real k: card ? card.s : 1
        readonly property string linesKey: lay ? JSON.stringify(lay.lines) : ""
        opacity: level
        x: lay && card ? Math.round(lay.x + lay.shift * card.pushed) : 0
        y: lay ? Math.round(lay.top) : 0
        width: lay ? Math.round(lay.col) : 0

        // Texts wider than their room (the layout's measures against the rendered ones), in px.
        function overflow(): var {
            const out = [];
            for (let i = 0; i < col.children.length; i++) {
                const c = col.children[i];
                if (c.visible && c.item && c.item.implicitWidth > width + 1)
                    out.push(Math.round(c.item.implicitWidth - width));
            }
            return out;
        }

        // (inside, `blk` can already be gone while an old block is torn down: hence the ?.)
        Column {
            id: col
            width: parent.width
            spacing: Math.round((blk?.fc ?? Arrange.FACES.full).gap * (blk?.k ?? 1))
            Repeater {
                // by value: a new layout with the same lines (the card only moved) keeps these items
                model: (blk?.linesKey ?? "") !== "" ? JSON.parse(blk.linesKey) : []
                Loader {
                    id: line
                    required property var modelData
                    width: (blk?.width ?? 0)
                    height: Math.round(modelData.h)
                    sourceComponent: modelData.k === "tt" ? nameLine : modelData.k === "ml" || modelData.k === "tm" ? textLines
                                   : modelData.k === "tg" ? tagLine : posLine
                    Component {
                        id: nameLine
                        Item {
                            implicitWidth: line.modelData.together && modelText.text !== "" ? modelText.x + modelText.implicitWidth : nameText.implicitWidth
                            implicitHeight: nameText.height
                            CardText { id: nameText; card: blk?.card ?? null; face: (blk?.fc ?? Arrange.FACES.full); role: "name"; text: blk?.card ? blk.card.port : "" }
                            CardText {
                                id: modelText
                                card: blk?.card ?? null
                                face: (blk?.fc ?? Arrange.FACES.full)
                                role: "model"
                                text: blk?.card ? blk.card.model : ""
                                visible: line.modelData.together && text !== ""
                                x: nameText.implicitWidth + Math.round((blk?.fc ?? Arrange.FACES.full).nmgap * (blk?.k ?? 1))
                                y: nameText.baselineOffset - baselineOffset
                            }
                        }
                    }
                    Component {
                        id: textLines
                        Column {
                            Repeater {
                                model: line.modelData.lines
                                CardText {
                                    required property var modelData
                                    card: blk?.card ?? null
                                    face: (blk?.fc ?? Arrange.FACES.full)
                                    role: line.modelData.k === "ml" ? "model" : "tm"
                                    text: String(modelData)
                                }
                            }
                        }
                    }
                    Component {
                        id: tagLine
                        Flow {
                            width: (blk?.width ?? 0)
                            spacing: Math.round((blk?.fc ?? Arrange.FACES.full).tgap * (blk?.k ?? 1))
                            Repeater {
                                model: blk?.card ? blk.card.tags.filter(t => line.modelData.tags.includes(t.text)) : []
                                Rectangle {
                                    id: tagBox
                                    required property var modelData
                                    width: tagText.implicitWidth + Math.round((blk?.fc ?? Arrange.FACES.full).tagPad * (blk?.k ?? 1))
                                    height: Math.round((blk?.fc ?? Arrange.FACES.full).tagLh * (blk?.k ?? 1))
                                    color: modelData.outline ? "transparent" : Qt.rgba(Tokens.color.darkGray.r, Tokens.color.darkGray.g, Tokens.color.darkGray.b, 0.16)
                                    border.width: modelData.outline && blk?.card ? Tokens.vline(Tokens.line(1, (blk?.k ?? 1)), blk.card.dpr) : 0
                                    border.color: blk?.card ? blk.card.textColor : Tokens.color.darkGray
                                    CardText { id: tagText; anchors.centerIn: parent; card: blk?.card ?? null; face: (blk?.fc ?? Arrange.FACES.full); role: "tag"; text: tagBox.modelData.text }
                                }
                            }
                        }
                    }
                    Component {
                        id: posLine
                        CardText { card: blk?.card ?? null; face: (blk?.fc ?? Arrange.FACES.full); role: "pos"; text: blk?.card ? blk.card.pos : "" }
                    }
                }
            }
        }
    }

    // A card's text in one role of a face (the same fonts the map measures with); its line box is
    // the layout's (name, model and tag lines as tall as their size, the mode's at 1.2).
    component CardText: Text {
        property var card: null       // this file's root (var: qmllint can't see its members through Item)
        property var face: Arrange.FACES.full
        property string role: "name"
        readonly property real k: card ? card.s : 1
        readonly property real px: role === "name" ? face.name : role === "model" ? face.model : role === "tm" ? face.tm : role === "tag" ? face.tag : 13
        color: card ? card.textColor : Tokens.color.darkGray
        opacity: role === "model" ? 0.78 : role === "tm" ? 0.9 : role === "pos" ? 0.8 : 1
        font.family: Tokens.type.body
        font.pixelSize: Math.max(1, Math.round(px * k))
        font.weight: role === "name" ? Font.Bold : role === "tag" ? Font.DemiBold : Font.Medium
        font.variableAxes: ({ "wght": role === "name" ? 700 : role === "tag" ? 600 : 500 })
        font.letterSpacing: k * (role === "name" ? face.nameLs : role === "model" ? face.modelLs : role === "tm" ? face.tmLs : role === "tag" ? face.tagLs : 0)
        font.features: ({ "tnum": 1 })
        lineHeightMode: Text.FixedHeight
        lineHeight: Math.max(1, Math.round((role === "tm" ? face.tmLh : px) * k))
        height: lineHeight                        // one line each: the box is the layout's, whatever the font's ascent
        verticalAlignment: Text.AlignVCenter
        renderType: Text.NativeRendering
    }
}
