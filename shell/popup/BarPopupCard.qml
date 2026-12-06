pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../services"
import "contents"

// spec 021 (contracts/janelinha.md, spec "A janelinha", FR-016 to FR-022): the card hung from the bar, with the
// trigger's plate and stem. It fills its window (the popup layer's, one per screen) and draws the card where the
// trigger is: 6 px under the bar, centered on the trigger and pushed 10 px inside the screen, or centered (DATE, a
// shortcut without a known trigger) (FR-017). Every edge is snapped to the screen's physical pixels (`dpr`, J3).
//   The card: an ink band on top (49 game px, the light square, the title typed in capitals, the summary on its right),
//   the body (the content, in a Loader, scrolled by whole rows when it passes the ceiling between the bar and the
//   screen's bottom), the footer (a plain rule and the shortcut to SYSTEM), and a hard ink shadow. Nothing dims.
//   The clocks run here, on this window's frames, and only on the card's own screen (`here`); each phase's end goes
//   back to Popups.advance(). `t` is the running clock, in ms:
//   open   (FR-018) the plate and stem drop (popupStemIn), the grid (openGrid), the triangles turn the card to paper
//          (openTris; TriangleReveal clipped to card and shadow), then the assembly: the title types, the summary, the
//          rule and the footer fade in, the content's rows cascade (motionRow / motionList, as PopupFrame), the kite
//          comes in last. Popup pace scales the grid and the triangles (Proportional: by the card's size against the
//          pause menu's panel, 0.5 to 1; Like the menu: 1); Popup triangles sets the cells (Half 120 × 60, Menu size
//          240 × 120 game px).
//   swap   (FR-020) the content leaves (tabOut), the body stays empty (tabGap), the frame slides and resizes to the new
//          trigger (popupSlide, OutCubic) while the old stem goes up and the new one drops, then the new content
//          cascades in. No triangles.
//   close  the triangles take the card (closeTris × pace), the stem goes up in the last popupStemOut.
// Without the shader (TriangleReveal.ok false) the card shows at the end of the stem and closes with the stem only.
// `fixedKind` (the gallery): the card draws that kind on its own, never talks to Popups, and holds the phase that
// freeze(mode, ms) asks for. freeze() also serves the lab (popupfx, J3).
Item {
    id: root

    property real s: 1
    property real dpr: 1
    property real barHeight: 0
    property bool here: false                    // the card's screen: draws and runs the clocks
    property string fixedKind: ""                // the gallery: this kind, no Popups
    property var fixedAnchor: null

    readonly property bool fixed: fixedKind !== ""
    readonly property string liveKind: fixed ? fixedKind : Popups.kind
    readonly property var liveAnchor: fixed ? fixedAnchor : Popups.anchor

    // What is drawn now (a swap changes it at the mount, not when Popups changes).
    property string shownKind: fixed ? fixedKind : ""
    property var shownAnchor: fixed ? fixedAnchor : null
    readonly property var content: loader.item
    readonly property string title: String(content?.title ?? "")
    readonly property string summary: String(content?.summary ?? "")
    readonly property var footer: content?.footer ?? null

    // --- geometry (logical px of the window = the screen) ------------------------------------------------
    readonly property real margin: Tokens.px(Tokens.space.popupMargin, s)
    readonly property real shadowD: Tokens.snap(Tokens.px(Tokens.shadow.popup, s), dpr)
    readonly property real bandH: title !== "" ? Tokens.snap(Tokens.px(49, s), dpr) : 0
    readonly property real footH: footer ? Tokens.snap(Tokens.px(54, s), dpr) : 0
    readonly property real pad: Tokens.px(22, s)
    readonly property real cardTop: Tokens.snap(barHeight + Tokens.px(Tokens.space.popupGapBelow, s), dpr)
    readonly property real maxH: Math.max(Tokens.px(120, s), height - cardTop - margin - shadowD)
    readonly property real contentH: Math.ceil(content?.implicitHeight ?? 0)
    readonly property real bodyH: Math.max(0, Math.min(contentH, maxH - bandH - footH))
    readonly property real targetW: Tokens.snap(Tokens.px(content?.wide ?? Tokens.space.popupWide, s), dpr)
    readonly property real targetH: Tokens.snap(bandH + bodyH + footH, dpr)
    readonly property real targetX: {
        const a = shownAnchor;
        const cx = a ? a.x + a.w / 2 : width / 2;
        return Tokens.snap(Math.max(margin, Math.min(width - targetW - margin - shadowD, cx - targetW / 2)), dpr);
    }
    // The frame, sliding only during a swap.
    property bool sliding: false
    property real fx: targetX
    property real fw: targetW
    property real fh: targetH
    Behavior on fx { enabled: root.sliding; NumberAnimation { duration: Tokens.motion.popupSlide; easing.type: Easing.OutCubic } }
    Behavior on fw { enabled: root.sliding; NumberAnimation { duration: Tokens.motion.popupSlide; easing.type: Easing.OutCubic } }
    Behavior on fh { enabled: root.sliding; NumberAnimation { duration: Tokens.motion.popupSlide; easing.type: Easing.OutCubic } }
    function stemCx(a: var): real {
        return a ? a.x + a.w / 2 : width / 2;
    }

    // --- the clocks ---------------------------------------------------------------------------------------
    property string mode: fixed ? "idle" : "none"   // none | open | swap | close | idle (settled)
    property real t: 0
    property bool frozen: false
    // When each mark of the running phase was reached (ms after Popups.at): first frame drawn (clock), grid, paper (the
    // triangles start), controls (assembling), landed (a swap's frame at the new trigger). For the lab (SC-012).
    property var marks: ({})
    function noteMark(name: string): void {
        if (fixed || marks[name] !== undefined)
            return;
        const m = Object.assign({}, marks);
        m[name] = Date.now() - Popups.at;
        marks = m;
    }
    onTChanged: {
        if (mode === "open") {
            if (t >= stemIn)
                noteMark("grid");
            if (t >= gridEnd)
                noteMark("paper");
        } else if (mode === "swap" && t >= mountEnd) {
            noteMark("landed");
        }
    }
    property int startedSerial: -1
    // Pace (FR-018): the grid and the triangles, against the pause menu's panel (1612 × 908 game px).
    readonly property real paceF: {
        const p = fixed ? "proportional" : Popups.pace;
        if (p === "menu")
            return 1;
        if (!(fw > 0) || !(s > 0))
            return 0.5;
        const a = (fw / s) * (Math.max(fh, Tokens.px(200, s)) / s);
        return Math.max(0.5, Math.min(1, Math.sqrt(a / (Tokens.space.popupW * Tokens.space.popupH))));
    }
    readonly property bool revealOk: reveal.ok
    readonly property int stemIn: Tokens.motion.popupStemIn
    readonly property int stemOut: Tokens.motion.popupStemOut
    property int gridEnd: 0
    property int trisEnd: 0
    property int buildEnd: 0
    property int closeEnd: 0
    property bool wasPaper: false                // the card was paper when the closing began (else: stem only)
    property bool built: true
    // the swap's marks
    readonly property int mountAt: Tokens.motion.tabOut + Tokens.motion.tabGap
    readonly property int mountEnd: mountAt + Tokens.motion.popupSlide
    property bool mounted: true
    property var oldAnchor: null

    // The assembly, from the end of the triangles (open) or the end of the slide (swap): ms in it.
    readonly property real buildT: mode === "open" ? t - trisEnd : mode === "swap" ? t - mountEnd : 1e6
    function lvl(start: real, dur: real): real {
        return Math.max(0, Math.min(1, (buildT - start) / Math.max(1, dur)));
    }
    readonly property real swapLevel: mode === "swap" && t < mountAt ? Math.max(0, 1 - t / Math.max(1, Tokens.motion.tabOut)) : 1
    readonly property real bodyLevel: (mode === "swap" && t < mountEnd) ? swapLevel * (t < mountAt ? 1 : 0)
        : lvl(0, Tokens.motion.buildBodyFade)
    readonly property real ruleDrawn: 1 - Math.pow(1 - lvl(0, Tokens.motion.buildRules), 4)
    readonly property real footLevel: (mode === "swap" && t < mountAt) ? swapLevel : lvl(120, Tokens.motion.buildFade)
    readonly property real summaryLevel: (mode === "swap" && t < mountAt) ? swapLevel : lvl(60, Tokens.motion.buildFade)
    property bool titleHeld: false

    readonly property real stemP: mode === "open" ? Math.min(1, t / Math.max(1, stemIn))
        : mode === "close" ? 1 - Math.max(0, Math.min(1, (t - (closeEnd - stemOut)) / Math.max(1, stemOut)))
        : mode === "swap" ? (t < mountAt ? 1 : Math.min(1, (t - mountAt) / Math.max(1, Tokens.motion.popupSlide)))
        : mode === "idle" ? 1 : 0
    readonly property real oldStemP: mode === "swap" && t >= mountAt ? 1 - Math.min(1, (t - mountAt) / Math.max(1, Tokens.motion.popupSlide)) : 0
    // The card's paper: hidden during the stem (open) and after a closing without triangles.
    readonly property bool paperShown: mode === "open" ? t >= stemIn
        : mode === "close" ? wasPaper && revealOk && t < closeEnd
        : mode === "swap" || mode === "idle"
    readonly property string revealMode: !revealOk ? "off"
        : mode === "open" ? (t < stemIn ? "off" : t < gridEnd ? "grid" : t < trisEnd ? "open" : "off")
        : mode === "close" && wasPaper ? "close" : "off"
    readonly property real revealElapsed: mode === "open" ? (t < gridEnd ? t - stemIn : t - gridEnd) : t
    readonly property real revealDuration: mode === "open" ? (t < gridEnd ? gridEnd - stemIn : trisEnd - gridEnd) : closeEnd

    function times(): void {
        const g = revealOk ? Math.round(Tokens.motion.openGrid * paceF) : 0;
        const tr = revealOk ? Math.round(Tokens.motion.openTris * paceF) : 0;
        gridEnd = stemIn + g;
        trisEnd = gridEnd + tr;
    }

    function stopClocks(): void {
        clock.stop();
        firstFrame.stop();
        slideEnd.stop();
    }
    // Everything in its final place (Reduce motion, Direct, the watchdog, the gallery).
    function settle(): void {
        stopClocks();
        shownKind = liveKind;
        shownAnchor = liveAnchor;
        sliding = false;
        mounted = true;
        mode = "idle";
        t = 0;
        titleHeld = false;
        titleText.complete();
        Qt.callLater(root.completeBody);
    }
    function startOpen(): void {
        stopClocks();
        startedSerial = Popups.serial;
        shownKind = liveKind;
        shownAnchor = liveAnchor;
        sliding = false;
        mounted = true;
        times();
        built = false;
        titleHeld = true;
        t = 0;
        marks = ({});
        mode = "open";
        if (frozen)
            return;
        firstFrame.restart();
    }
    function runClock(to: int): void {
        clock.stop();
        clock.from = t;
        clock.to = to;
        clock.duration = Math.max(1, to - t);
        clock.start();
    }
    // The clock starts with the window's first frames (a new layer takes a frame or two to show, J4).
    FrameAnimation {
        id: firstFrame
        property int ticks: 0
        onRunningChanged: if (running) ticks = 0
        onTriggered: {
            if (++ticks < 2)
                return;
            stop();
            root.noteMark("clock");
            root.runClock(root.trisEnd);
        }
    }
    function build(at: real): void {
        if (built)
            return;
        built = true;
        titleHeld = false;
        titleText.start();
        const end = enterBody(0, Tokens.motion.cascadeStep * 4);
        const titleMs = titleText.plannedMs;
        buildEnd = Math.round(at + Math.min(900, Math.max(300, end, titleMs)));
        if (!frozen)
            runClock(buildEnd);
    }
    function startSwap(): void {
        stopClocks();
        startedSerial = Popups.serial;
        if (mode === "none" || mode === "close") {
            startOpen();
            return;
        }
        oldAnchor = shownAnchor;
        marks = ({});
        mounted = false;
        built = false;
        t = 0;
        mode = "swap";
        if (frozen)
            return;
        runClock(mountAt);
    }
    function mount(): void {
        if (mounted)
            return;
        mounted = true;
        titleHeld = true;
        sliding = true;
        shownKind = liveKind;
        shownAnchor = liveAnchor;
        slideEnd.restart();
        if (!frozen)
            runClock(mountEnd);
    }
    Timer {
        id: slideEnd
        interval: Tokens.motion.popupSlide + 20
        onTriggered: root.sliding = false
    }
    function startClose(): void {
        stopClocks();
        wasPaper = (mode === "open" && t >= trisEnd) || mode === "swap" || mode === "idle";
        const tri = wasPaper && revealOk ? Math.round(Tokens.motion.closeTris * paceF) : 0;
        closeEnd = Math.max(stemOut, tri);
        t = 0;
        mode = "close";
        reveal.seed = Math.floor(Math.random() * 100000);
        if (frozen)
            return;
        runClock(closeEnd);
    }
    NumberAnimation {
        id: clock
        target: root
        property: "t"
        onFinished: root.clockEnd()
    }
    function report(from: string, to: string): void {
        if (!fixed && here)
            Popups.advance(from, to);
    }
    function clockEnd(): void {
        if (mode === "open") {
            if (!built) {
                noteMark("controls");
                report("opening", "assembling");
                if (mode === "open" && !built)
                    build(trisEnd);
            } else {
                mode = "idle";
                report("assembling", "open");
            }
        } else if (mode === "swap") {
            if (!mounted)
                mount();
            else if (!built)
                build(mountEnd);
            else {
                mode = "idle";
                report("swapping", "open");
            }
        } else if (mode === "close") {
            mode = "none";
            report("closing", "closed");
        }
    }
    // Follows the controller (only the card's own screen runs).
    function sync(): void {
        if (fixed || frozen)
            return;
        if (!here) {
            stopClocks();
            mode = "none";
            return;
        }
        const ph = Popups.phase;
        if (ph === "opening") {
            if (mode !== "open" || startedSerial !== Popups.serial)
                startOpen();
        } else if (ph === "swapping") {
            if (startedSerial !== Popups.serial) {
                if (mode === "swap" && !mounted)
                    startedSerial = Popups.serial;   // the mount picks the newest one
                else
                    startSwap();
            }
        } else if (ph === "closing") {
            if (mode !== "close")
                startClose();
        } else if (ph === "open" || ph === "assembling") {
            if (mode === "none" || mode === "close" || (mode === "idle" && startedSerial !== Popups.serial)) {
                startedSerial = Popups.serial;
                settle();
            }
        }
    }
    Connections {
        target: root.fixed ? null : Popups
        // after the event: Popups.apply() changes the fields, the serial and the phase one after another
        function onPhaseChanged(): void { Qt.callLater(root.sync); }
        function onSerialChanged(): void { Qt.callLater(root.sync); }
    }
    onHereChanged: Qt.callLater(root.sync)
    Component.onCompleted: {
        if (fixed)
            settle();
        else
            sync();
    }

    // The gallery and the lab (J3): hold one moment of a phase. mode "open" | "swap" | "close" | "idle"; ms in it.
    // The last freeze(): a card that has no size yet (the gallery's, just made) holds it until it has one, and the
    // shader's late answer redoes it (the phases' marks depend on both).
    property var held: null
    property bool heldWaiting: false
    onRevealOkChanged: if (frozen && held) Qt.callLater(() => root.freeze(held[0], held[1]))
    onFhChanged: if (heldWaiting && fw > 0 && fh > 0) Qt.callLater(() => root.freeze(held[0], held[1]))
    onFwChanged: if (heldWaiting && fw > 0 && fh > 0) Qt.callLater(() => root.freeze(held[0], held[1]))
    function freeze(m: string, ms: real): void {
        frozen = true;
        held = [m, ms];
        heldWaiting = !(fw > 0 && fh > 0);
        if (heldWaiting) {
            stopClocks();
            return;
        }
        stopClocks();
        if (m === "idle" || m === "") {
            settle();
            return;
        }
        if (m === "open") {
            startOpen();
            t = ms;
            if (t >= trisEnd) {
                build(trisEnd);
                titleText.complete();
                completeBody();
            }
        } else if (m === "swap") {
            mode = "idle";
            startSwap();
            t = ms;
            if (t >= mountAt)
                mount();
            if (t >= mountEnd) {
                sliding = false;
                build(mountEnd);
                titleText.complete();
                completeBody();
            }
        } else if (m === "close") {
            mode = "idle";
            startClose();
            t = ms;
        }
    }
    function unfreeze(): void {
        frozen = false;
        held = null;
        settle();
        sync();
    }

    // --- the content's motion rows (as PopupFrame) -----------------------------------------------------------
    function walk(item: var, visit: var): void {
        if (!item || !item.visible)
            return;
        if (visit(item))
            return;
        const kids = item.children;
        for (let i = 0; i < kids.length; i++)
            walk(kids[i], visit);
    }
    function enterBody(delay: int, kiteAt: int): int {
        let d = delay, end = 0;
        walk(loader.item, it => {
            if (it.motionList !== undefined) {
                const r = it.enter(d, kiteAt);
                d = r.next;
                end = Math.max(end, r.end);
                return true;
            }
            if (it.motionRow !== undefined) {
                end = Math.max(end, it.enter(d, kiteAt));
                d += Tokens.motion.cascadeStep;
                return true;
            }
            return false;
        });
        const c = content;
        if (c && typeof c.enter === "function")
            c.enter();
        return end;
    }
    function completeBody(): void {
        walk(loader.item, it => {
            if (it.motionRow !== undefined) {
                it.complete();
                return true;
            }
            if (it.motionList !== undefined) {
                it.enter(0, -1);
                return true;
            }
            return false;
        });
    }

    // --- drawing ----------------------------------------------------------------------------------------------
    BarPopupStem {
        s: root.s
        dpr: root.dpr
        topY: root.barHeight
        bottomY: root.cardTop
        cx: root.stemCx(root.oldAnchor)
        plateW: root.oldAnchor ? root.oldAnchor.w : 0
        progress: root.oldStemP
        visible: root.here && root.oldStemP > 0
    }
    BarPopupStem {
        s: root.s
        dpr: root.dpr
        topY: root.barHeight
        bottomY: root.cardTop
        cx: root.stemCx(root.shownAnchor)
        plateW: root.shownAnchor ? root.shownAnchor.w : 0
        progress: root.stemP
        visible: root.here && root.stemP > 0
    }

    // The card and its shadow: the triangles' texture.
    Item {
        id: cardBox
        x: root.fx
        y: root.cardTop
        width: root.fw + root.shadowD
        height: root.fh + root.shadowD
        visible: root.here && root.paperShown && root.shownKind !== ""

        Rectangle {
            x: root.shadowD
            y: root.shadowD
            width: root.fw
            height: root.fh
            color: Tokens.color.darkGray
        }
        Item {
            id: frame
            width: root.fw
            height: root.fh
            clip: true

            Rectangle {
                anchors.fill: parent
                color: Tokens.color.lightYellow
            }
            // clicks on the card stay on the card; hover keeps an Open on: Hover card open
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                hoverEnabled: true
                onContainsMouseChanged: if (!root.fixed) Popups.cardHover(containsMouse)
            }

            // the band
            Rectangle {
                id: band
                width: parent.width
                height: root.bandH
                visible: root.bandH > 0
                color: Tokens.color.darkGray
                Square {
                    id: mark
                    x: root.pad
                    anchors.verticalCenter: parent.verticalCenter
                    s: root.s
                    size: 14
                    color: Tokens.color.lightYellow
                }
                TypedText {
                    id: titleText
                    x: mark.x + mark.width + Tokens.px(14, root.s)
                    width: Math.max(0, summaryLabel.x - x - Tokens.px(14, root.s))
                    anchors.verticalCenter: parent.verticalCenter
                    s: root.s
                    role: "cardHeader"
                    color: Tokens.color.lightYellow
                    text: root.title
                    tip: "letter"
                    cps: Tokens.motion.titleCps
                    maxLines: 1
                    instant: Tokens.instant || root.frozen
                    opacity: root.titleHeld ? 0 : root.swapLevel
                }
                Label {
                    id: summaryLabel
                    anchors.right: parent.right
                    anchors.rightMargin: root.pad
                    anchors.verticalCenter: parent.verticalCenter
                    s: root.s
                    role: "cardHeader"
                    color: Tokens.color.lightYellow
                    font.features: ({ "tnum": 1 })
                    text: root.summary
                    opacity: root.summaryLevel
                }
            }

            // the body: the content, scrolled by whole rows past the ceiling
            Item {
                id: body
                y: root.bandH
                width: parent.width
                height: root.bodyH
                clip: true
                opacity: root.bodyLevel

                property real scrollY: 0
                readonly property real maxScroll: Math.max(0, root.contentH - height)
                readonly property real rowStep: Tokens.px(Tokens.space.listItemH, root.s)
                onMaxScrollChanged: scrollY = Math.min(scrollY, maxScroll)

                Loader {
                    id: loader
                    y: -body.scrollY
                    width: parent.width
                    active: root.shownKind !== ""
                    sourceComponent: Popups.componentOf(root.shownKind)
                    onLoaded: {
                        body.scrollY = 0;
                        const c = item as PopupContent;
                        if (c) {
                            c.s = Qt.binding(() => root.s);
                            c.maxBody = Qt.binding(() => Math.max(0, root.maxH - root.bandH - root.footH));
                        }
                    }
                }
                WheelHandler {
                    enabled: body.maxScroll > 0
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    property real acc: 0
                    onWheel: event => {
                        acc += event.angleDelta.y;
                        while (Math.abs(acc) >= 120) {
                            const dir = acc > 0 ? -1 : 1;
                            acc -= acc > 0 ? 120 : -120;
                            body.scrollY = Math.max(0, Math.min(body.maxScroll, body.scrollY + dir * body.rowStep));
                        }
                    }
                }
            }

            // the footer: a plain rule and the shortcut to SYSTEM
            Item {
                id: foot
                y: root.bandH + root.bodyH
                width: parent.width
                height: root.footH
                visible: root.footH > 0

                Item {
                    x: root.pad
                    y: Tokens.px(8, root.s)
                    width: Math.round((parent.width - 2 * root.pad) * root.ruleDrawn)
                    height: footRule.implicitHeight
                    clip: root.ruleDrawn < 1
                    Rule {
                        id: footRule
                        width: foot.width - 2 * root.pad
                        s: root.s
                        color: Tokens.color.darkGray
                    }
                }
                Label {
                    id: footLabel
                    x: root.pad
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: Tokens.px(5, root.s)
                    s: root.s
                    role: "small"
                    color: footMouse.containsMouse ? Tokens.color.darkGray : Tokens.color.mediumGray
                    text: root.footer ? `${String(root.footer.label ?? "")} ▸` : ""
                    opacity: root.footLevel
                }
                MouseArea {
                    id: footMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.mode === "idle" || root.buildT >= 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!root.fixed) Popups.openSystem(root.footer)
                }
            }
        }
    }

    // The grid and the triangles over the card and its shadow (spec 013's TriangleReveal). Popup triangles: Half draws
    // the cells at half the menu's (the shader's cell is triW × triH × s).
    TriangleReveal {
        id: reveal
        x: cardBox.x
        y: cardBox.y
        width: cardBox.width
        height: cardBox.height
        panelW: root.fw
        panelH: root.fh
        target: cardBox
        s: root.s * ((root.fixed ? "half" : Popups.triangles) === "menu" ? 1 : Tokens.motion.popupTriHalfW / Tokens.motion.triW)
        dpr: root.dpr
        visible: root.here
        mode: root.here ? root.revealMode : "off"
        elapsed: root.revealElapsed
        duration: root.revealDuration
    }

    // The content's keys first (contracts/janelinha.md), then the card's: ↑↓ scroll a content that has no keys of its
    // own; Esc and Tab are the layer's.
    function keys(event: var): bool {
        const c = content;
        if (c && typeof c.keys === "function" && c.keys(event))
            return true;
        if ((event.key === Qt.Key_Down || event.key === Qt.Key_Up) && body.maxScroll > 0) {
            const dir = event.key === Qt.Key_Down ? 1 : -1;
            body.scrollY = Math.max(0, Math.min(body.maxScroll, body.scrollY + dir * body.rowStep));
            return true;
        }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && footer && !(c?.rows?.length > 0)) {
            Popups.openSystem(footer);
            return true;
        }
        return false;
    }

    function detail(): var {
        return {
            box: { x: Math.round(fx), y: Math.round(cardTop), w: Math.round(fw), h: Math.round(fh) },
            summary: summary,
            rows: Array.isArray(content?.rows) ? content.rows : [],
            list: content?.list ?? null,
            menu: content?.menu ?? null,
            loops: Array.isArray(content?.loops) ? content.loops : [],
            // front B: extra fields for the lab (not in the frozen contract's list): the band's title, the footer's text
            // and the card's motion
            title: title,
            footer: footer ? String(footer.label ?? "") : "",
            card: {
                mode: mode, t: Math.round(t), shown: shownKind, paper: paperShown && cardBox.visible, reveal: revealMode,
                revealOk: revealOk, pace: Popups.pace, paceF: Math.round(paceF * 100) / 100, triangles: Popups.triangles,
                cell: [Math.round(reveal.s * Tokens.motion.triW * 10) / 10, Math.round(reveal.s * Tokens.motion.triH * 10) / 10],
                stem: Math.round(stemP * 100) / 100, sliding: sliding, scroll: Math.round(body.scrollY),
                maxScroll: Math.round(body.maxScroll), dpr: dpr, shadow: shadowD,
                marks: marks,
                times: { stem: stemIn, gridEnd: gridEnd, trisEnd: trisEnd, buildEnd: buildEnd, closeEnd: closeEnd },
                anchor: shownAnchor,
                // J3: the card's edges in physical px (whole numbers when on the grid)
                phys: [fx * dpr, cardTop * dpr, fw * dpr, fh * dpr, shadowD * dpr].map(v => Math.round(v * 1000) / 1000)
            }
        };
    }
}
