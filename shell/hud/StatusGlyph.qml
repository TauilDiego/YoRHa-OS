import QtQuick
import QtQuick.Shapes
import "../ds"

// spec 021 (FR-006, FR-009, FR-010): the status icons' glyphs, our own, in ink, on a 16 × 16 grid drawn over the
// status icon's box (Tokens.space.statusIcon game px × s): straight lines and 45° diagonals, from the 02.12 prototype
// (central/janelas-da-barra). Every corner is rounded to the physical pixel (`phaseX`/`phaseY` say how far this item's
// origin sits from the physical grid), so in 1.25 nothing has a half-pixel fringe. Parts not reached (Wi-Fi bands,
// volume bars, Bluetooth off) are drawn at 28%; the mute cross and a low battery in `alert`.
//   kind: network | bluetooth | sound | battery; state and level as in BarStatus.icons (data-model "Ícone de estado").
Item {
    id: root

    property string kind: ""
    property string glyphState: ""
    property int level: -1
    property real s: 1
    property real dpr: 1
    property real phaseX: 0
    property real phaseY: 0
    property color ink: "black"
    property color alert: "red"
    readonly property real offAlpha: 0.28

    implicitWidth: Tokens.px(Tokens.space.statusIcon, s)
    implicitHeight: implicitWidth

    // --- the drawings, in grid units --------------------------------------------------------------------
    // { t: "poly", p: [[x, y], …] } filled · { t: "rect", x, y, w, h } · { t: "frame", x, y, w, h, k } an outline k thick ·
    // { t: "line", p: [[x, y], …] } a 1.5-unit stroke; `r`: "on" (default), "off" (28%) or "alert".
    function parts(): var {
        const on = r => r ? "on" : "off";
        switch (kind) {
        case "network": {
            if (glyphState === "airplane")
                return [{ t: "poly", p: [[7, 1], [9, 1], [9, 15], [7, 15]] },
                        { t: "poly", p: [[9, 5], [15, 10], [15, 12], [9, 9]] }, { t: "poly", p: [[7, 5], [7, 9], [1, 12], [1, 10]] },
                        { t: "poly", p: [[9, 12], [11, 15], [9, 15]] }, { t: "poly", p: [[7, 12], [7, 15], [5, 15]] }];
            if (glyphState === "wired")
                return [{ t: "frame", x: 1, y: 2, w: 14, h: 9, k: 1.5 },
                        { t: "rect", x: 4, y: 5, w: 1.5, h: 3 }, { t: "rect", x: 7.25, y: 5, w: 1.5, h: 3 }, { t: "rect", x: 10.5, y: 5, w: 1.5, h: 3 },
                        { t: "rect", x: 6, y: 11, w: 4, h: 2 }, { t: "rect", x: 7.25, y: 13, w: 1.5, h: 3 }];
            const lit = glyphState === "wifi" ? Math.max(0, Math.min(3, level)) : -1;
            const out = [{ t: "poly", p: [[0, 3], [16, 3], [14, 5], [2, 5]], r: on(lit >= 3) },
                         { t: "poly", p: [[3, 6.5], [13, 6.5], [11, 8.5], [5, 8.5]], r: on(lit >= 2) },
                         { t: "poly", p: [[6, 10], [10, 10], [8, 12]], r: on(lit >= 1) },
                         { t: "rect", x: 7, y: 13.5, w: 2, h: 2, r: on(lit >= 0) }];
            if (glyphState === "off")
                out.push({ t: "line", p: [[2, 14], [14, 2]] });
            return out;
        }
        case "bluetooth": {
            const r = on(glyphState !== "off");
            const out = [{ t: "line", p: [[4.5, 4.5], [11.5, 11.5], [8, 15], [8, 1], [11.5, 4.5], [4.5, 11.5]], r: r }];
            if (glyphState === "connected")
                out.push({ t: "rect", x: 1, y: 7, w: 2, h: 2 }, { t: "rect", x: 13, y: 7, w: 2, h: 2 });
            return out;
        }
        case "sound": {
            const out = [{ t: "poly", p: [[1, 6], [4, 6], [8, 2], [8, 14], [4, 10], [1, 10]] }];
            if (glyphState === "muted")
                return out.concat([{ t: "line", p: [[10.5, 5.5], [15.5, 10.5]], r: "alert" }, { t: "line", p: [[15.5, 5.5], [10.5, 10.5]], r: "alert" }]);
            return out.concat([[9.75, 6, 4], [12, 4, 8], [14.25, 2, 12]].map((b, i) => ({ t: "rect", x: b[0], y: b[1], w: 1.5, h: b[2], r: on(i < level) })));
        }
        case "battery": {
            const r = glyphState === "low" ? "alert" : "on";
            const out = [{ t: "frame", x: 0, y: 4, w: 14, h: 8, k: 1.5, r: r }, { t: "rect", x: 14, y: 6.5, w: 2, h: 3, r: r }];
            if (glyphState === "charging")
                return out.concat([{ t: "poly", p: [[8, 5.5], [4.5, 8.5], [7, 8.5], [6, 10.5], [9.5, 7.5], [7, 7.5]], r: r }]);
            return out.concat([2.25, 4.75, 7.25, 9.75].slice(0, Math.max(0, Math.min(4, level)))
                .map(x => ({ t: "rect", x: x, y: 6.25, w: 2, h: 3.5, r: r })));
        }
        }
        return [];
    }

    // --- to SVG paths, snapped to the physical pixel ----------------------------------------------------
    readonly property real unit: width / 16
    function sx(g: real): real {
        return Math.round((phaseX + g * unit) * dpr) / dpr - phaseX;
    }
    function sy(g: real): real {
        return Math.round((phaseY + g * unit) * dpr) / dpr - phaseY;
    }
    function polyOf(pts: var, close: bool): string {
        return pts.map((q, i) => `${i ? "L" : "M"}${sx(q[0])} ${sy(q[1])}`).join("") + (close ? "Z" : "");
    }
    function rectOf(x: real, y: real, w: real, h: real): string {
        return polyOf([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], true);
    }
    // { fill: { on, off, alert }, line: { on, off, alert } } → path strings
    readonly property var paths: {
        const fill = { on: "", off: "", alert: "" }, line = { on: "", off: "", alert: "" };
        void width; void dpr; void phaseX; void phaseY;
        for (const q of parts()) {
            const r = q.r ?? "on";
            if (q.t === "poly")
                fill[r] += polyOf(q.p, true);
            else if (q.t === "rect")
                fill[r] += rectOf(q.x, q.y, q.w, q.h);
            else if (q.t === "frame")
                fill[r] += rectOf(q.x, q.y, q.w, q.h) + rectOf(q.x + q.k, q.y + q.k, q.w - 2 * q.k, q.h - 2 * q.k);
            else if (q.t === "line")
                line[r] += polyOf(q.p, false);
        }
        return { fill: fill, line: line };
    }
    readonly property real stroke: Tokens.vline(1.5 * unit, dpr)
    function faded(c: color): color {
        return Qt.rgba(c.r, c.g, c.b, c.a * offAlpha);
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        GlyphFill { svg: root.paths.fill.on; fillColor: root.ink }
        GlyphFill { svg: root.paths.fill.off; fillColor: root.faded(root.ink) }
        GlyphFill { svg: root.paths.fill.alert; fillColor: root.alert }
        GlyphLine { lineWidth: root.stroke; svg: root.paths.line.on; strokeColor: root.ink }
        GlyphLine { lineWidth: root.stroke; svg: root.paths.line.off; strokeColor: root.faded(root.ink) }
        GlyphLine { lineWidth: root.stroke; svg: root.paths.line.alert; strokeColor: root.alert }
    }

    component GlyphFill: ShapePath {
        id: gf
        property string svg: ""
        strokeWidth: -1
        strokeColor: "transparent"
        fillRule: ShapePath.OddEvenFill
        PathSvg { path: gf.svg !== "" ? gf.svg : "M0 0Z" }
    }
    component GlyphLine: ShapePath {
        id: gl
        property string svg: ""
        property real lineWidth: 1
        strokeWidth: gl.svg !== "" ? gl.lineWidth : -1
        fillColor: "transparent"
        capStyle: ShapePath.FlatCap
        joinStyle: ShapePath.MiterJoin
        PathSvg { path: gl.svg !== "" ? gl.svg : "M0 0Z" }
    }
}
