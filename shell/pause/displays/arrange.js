.pragma library

// spec 018, front B: the DISPLAYS tab's arithmetic, from the approved prototype (1794017700-da09).
// What a screen is with the draft on top, what each option row offers, the map's geometry in
// logical px (the way Hyprland places screens: physical ÷ scale, swapped standing up) and the
// card's layout. Pure functions: no QML, no service. The page turns their results into
// Displays.set() calls, so every change goes through the service's frozen interface.

// --- a screen with the draft ------------------------------------------------------------------------
function logical(w, h, scale, transform) {
    var s = Number(scale) > 0 ? Number(scale) : 1;
    var lw = Math.floor(Number(w) / s + 0.5), lh = Math.floor(Number(h) / s + 0.5);
    return (Number(transform) % 2) === 1 ? { lw: lh, lh: lw } : { lw: lw, lh: lh };
}

// `sc` a screen of Displays.screens, `d` its draft (or undefined), `all` every screen (the mirror's
// source comes as a port from the compositor and as an id from the draft: both become an id).
function effective(sc, d, all) {
    d = d || {};
    var liveMirror = "";
    if (sc.mirrorOf) {
        for (var i = 0; i < all.length; i++)
            if (all[i].name === sc.mirrorOf || all[i].id === sc.mirrorOf)
                liveMirror = all[i].id;
        if (liveMirror === "")
            liveMirror = String(sc.mirrorOf);
    }
    var mode = d.mode !== undefined ? d.mode : sc.mode;
    var e = {
        id: sc.id, name: sc.name, number: sc.number, label: sc.label, embedded: sc.embedded === true,
        description: sc.description || "", model: sc.model || "", flags: sc.flags || [],
        modes: Array.isArray(sc.modes) ? sc.modes : [], fileRule: sc.fileRule || null, saved: sc.saved || null,
        substitute: sc.substitute || null,
        enabled: d.enabled !== undefined ? d.enabled === true : sc.enabled !== false,
        mode: { w: Number(mode.w) || 0, h: Number(mode.h) || 0, hz: Number(mode.hz) || 0 },
        scale: d.scale !== undefined ? Number(d.scale) : Number(sc.scale) || 1,
        transform: d.transform !== undefined ? Number(d.transform) : Number(sc.transform) || 0,
        x: d.x !== undefined ? Number(d.x) : Number(sc.x) || 0,
        y: d.y !== undefined ? Number(d.y) : Number(sc.y) || 0,
        mirror: d.mirror !== undefined ? String(d.mirror) : liveMirror
    };
    var size = logical(e.mode.w, e.mode.h, e.scale, e.transform);
    e.lw = size.lw;
    e.lh = size.lh;
    return e;
}

function effectiveAll(screens, draft) {
    var all = Array.isArray(screens) ? screens : [];
    var ds = (draft && draft.screens) || {};
    return all.map(function (sc) { return effective(sc, ds[sc.id], all); });
}

function byId(list, id) {
    for (var i = 0; i < list.length; i++)
        if (list[i].id === id)
            return list[i];
    return null;
}
function indexOfId(list, id) {
    for (var i = 0; i < list.length; i++)
        if (list[i].id === id)
            return i;
    return -1;
}

// On the map: on and not mirroring (a mirror sits on its source, with no place of its own).
function inLayout(e) {
    return e.enabled && !e.mirror;
}
function rect(e) {
    return { x: e.x, y: e.y, w: e.lw, h: e.lh };
}
function overlap(a, b) {
    return a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;
}
function touching(a, b) {
    var vx = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
    var vy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
    return ((a.x + a.w === b.x || b.x + b.w === a.x) && vy > 0) || ((a.y + a.h === b.y || b.y + b.h === a.y) && vx > 0);
}

// A deep copy, to work on before turning the result into set() calls.
function clone(list) {
    return list.map(function (e) { return Object.assign({}, e, { mode: Object.assign({}, e.mode) }); });
}
function resized(e) {
    var size = logical(e.mode.w, e.mode.h, e.scale, e.transform);
    e.lw = size.lw;
    e.lh = size.lh;
}

// The smallest position at 0,0 (FR-015).
function normalize(list) {
    var L = list.filter(inLayout);
    if (!L.length)
        return;
    var mx = Math.min.apply(null, L.map(function (m) { return m.x; }));
    var my = Math.min.apply(null, L.map(function (m) { return m.y; }));
    L.forEach(function (m) { m.x -= mx; m.y -= my; });
}

// Where screen `i` can go: beside every other one, aligned at the start, the middle or the end,
// never over another.
function slots(list, i) {
    var M = list[i], out = [], seen = {};
    list.forEach(function (P, j) {
        if (j === i || !inLayout(P))
            return;
        var p = rect(P);
        var ys = [p.y, Math.round(p.y + (p.h - M.lh) / 2), p.y + p.h - M.lh];
        var xs = [p.x, Math.round(p.x + (p.w - M.lw) / 2), p.x + p.w - M.lw];
        ys.forEach(function (y) { out.push({ x: p.x + p.w, y: y }); out.push({ x: p.x - M.lw, y: y }); });
        xs.forEach(function (x) { out.push({ x: x, y: p.y + p.h }); out.push({ x: x, y: p.y - M.lh }); });
    });
    return out.filter(function (c) {
        var key = c.x + "," + c.y;
        if (seen[key])
            return false;
        seen[key] = true;
        var r = { x: c.x, y: c.y, w: M.lw, h: M.lh };
        return !list.some(function (P, j) { return j !== i && inLayout(P) && overlap(r, rect(P)); });
    });
}
function nearestSlot(list, i, x, y) {
    var best = null, bd = Infinity;
    slots(list, i).forEach(function (c) {
        var d = Math.hypot(c.x - x, c.y - y);
        if (d < bd) {
            bd = d;
            best = c;
        }
    });
    return best;
}
// M and an arrow: the next slot that way (null: none).
function slotToward(list, i, dx, dy) {
    var r = rect(list[i]), best = null, bd = Infinity;
    slots(list, i).forEach(function (c) {
        var vx = c.x - r.x, vy = c.y - r.y, prim = dx ? vx * dx : vy * dy, sec = Math.abs(dx ? vy : vx);
        if (prim <= 0)
            return;
        var d = prim + sec * 3;
        if (d < bd) {
            bd = d;
            best = c;
        }
    });
    return best;
}

// Screen `i` changed size (mode, scale, rotation) in `list` (already changed); `old` is its rect
// before. The neighbours on its right and under it follow its edges, so nothing opens nor overlaps
// (FR-015), then the smallest position goes to 0,0. Works on `list`.
function glue(list, i, old) {
    var M = list[i], nw = rect(M);
    if (inLayout(M)) {
        var dW = nw.w - old.w, dH = nw.h - old.h;
        list.forEach(function (N, j) {
            if (j === i || !inLayout(N))
                return;
            var n = rect(N);
            if (n.x >= old.x + old.w)
                N.x += dW;
            else if (n.x + n.w === old.x && n.y + n.h === old.y + old.h && n.y !== old.y)
                N.y += dH;                        // bottom-aligned on the left stays so (top-aligned stays put)
            if (n.y >= old.y + old.h)
                N.y += dH;
            else if (n.y + n.h === old.y && n.x + n.w === old.x + old.w && n.x !== old.x)
                N.x += dW;
        });
    }
    normalize(list);
}

// A screen that comes back (turned on, or no longer a mirror): to the right of the others, at the top.
function placeRight(list, i) {
    var L = list.filter(function (o, j) { return j !== i && inLayout(o); });
    var m = list[i];
    if (!L.length) {
        m.x = 0;
        m.y = 0;
        return;
    }
    m.x = Math.max.apply(null, L.map(function (o) { return o.x + o.lw; }));
    m.y = Math.min.apply(null, L.map(function (o) { return o.y; }));
}

// S: screen `i` and the neighbour that touches it trade places (FR-016). Returns { a, b } (ids, the
// left or top one first) or null; works on `list`.
function swap(list, i) {
    var m = list[i];
    if (!inLayout(m))
        return null;
    var r = rect(m), pick = null;
    var order = ["r", "l", "b", "t"];
    for (var k = 0; k < order.length && !pick; k++) {
        var side = order[k];
        for (var j = 0; j < list.length && !pick; j++) {
            var P = list[j];
            if (j === i || !inLayout(P))
                continue;
            var p = rect(P);
            if (!touching(r, p))
                continue;
            if ((side === "r" && p.x === r.x + r.w) || (side === "l" && p.x + p.w === r.x)
                || (side === "b" && p.y === r.y + r.h) || (side === "t" && p.y + p.h === r.y))
                pick = { j: j, side: side };
        }
    }
    if (!pick)
        return null;
    var A = m, B = list[pick.j];
    if (pick.side === "l" || pick.side === "t") {
        var t = A;
        A = B;
        B = t;
    }
    var a = rect(A), b = rect(B), al;
    if (pick.side === "r" || pick.side === "l") {
        al = b.y === a.y ? "s" : b.y + b.h === a.y + a.h ? "e" : Math.abs(b.y + b.h / 2 - (a.y + a.h / 2)) < 1 ? "c" : "s";
        B.x = a.x;
        A.x = a.x + b.w;
        B.y = al === "s" ? a.y : al === "e" ? a.y + a.h - b.h : Math.round(a.y + (a.h - b.h) / 2);
        A.y = a.y;
    } else {
        al = b.x === a.x ? "s" : b.x + b.w === a.x + a.w ? "e" : "c";
        B.y = a.y;
        A.y = a.y + b.h;
        B.x = al === "s" ? a.x : al === "e" ? a.x + a.w - b.w : Math.round(a.x + (a.w - b.w) / 2);
        A.x = a.x;
    }
    normalize(list);
    return { a: A.id, b: B.id };
}

// Overlaps (FR-014: Apply refuses them) and screens touching no other (a note on the plate).
function problems(list) {
    var L = [], bad = {}, nbad = 0, alone = [];
    list.forEach(function (e, i) { if (inLayout(e)) L.push(i); });
    L.forEach(function (a) {
        L.forEach(function (b) {
            if (a < b && overlap(rect(list[a]), rect(list[b]))) {
                if (!bad[list[a].id]) nbad++;
                if (!bad[list[b].id]) nbad++;
                bad[list[a].id] = true;
                bad[list[b].id] = true;
            }
        });
    });
    if (L.length > 1 && nbad === 0) {
        var seen = {}, q = [L[0]];
        seen[L[0]] = true;
        while (q.length) {
            var a = q.shift();
            L.forEach(function (b) {
                if (!seen[b] && touching(rect(list[a]), rect(list[b]))) {
                    seen[b] = true;
                    q.push(b);
                }
            });
        }
        alone = L.filter(function (i) { return !seen[i]; }).map(function (i) { return list[i].id; });
    }
    return { bad: bad, overlap: nbad > 0, alone: alone };
}

// The positions that differ between two lists of the same screens: [{ id, x, y }].
function moves(before, after) {
    var out = [];
    after.forEach(function (e) {
        var b = byId(before, e.id);
        if (b && inLayout(e) && (b.x !== e.x || b.y !== e.y))
            out.push({ id: e.id, x: e.x, y: e.y });
    });
    return out;
}

// --- the option rows (FR-005 to FR-013) -----------------------------------------------------------------
function same(a, b) {
    return Math.abs(Number(a) - Number(b)) < 0.005;
}
// The resolutions the screen lists, in its order; one in use outside the list comes first, as it is.
function resolutions(e) {
    var out = [];
    e.modes.forEach(function (m) {
        if (!out.some(function (r) { return r.w === m.w && r.h === m.h; }))
            out.push({ w: m.w, h: m.h });
    });
    if (!out.some(function (r) { return r.w === e.mode.w && r.h === e.mode.h; }))
        out.unshift({ w: e.mode.w, h: e.mode.h, outside: true });
    return out;
}
// The rates of one resolution, exact as the list has them (FR-007).
function rates(e, w, h) {
    var out = [];
    e.modes.forEach(function (m) {
        if (m.w === w && m.h === h && !out.some(function (r) { return same(r, m.hz); }))
            out.push(m.hz);
    });
    return out;
}
// Scales that give whole logical pixels in that mode, 1× to 3×, in steps Hyprland takes (FR-008).
function validScales(w, h) {
    var out = [];
    for (var k = 120; k <= 360; k++) {
        var s = k / 120, a = w / s, b = h / s;
        if (Math.abs(a - Math.round(a)) > 1e-6 || Math.abs(b - Math.round(b)) > 1e-6)
            continue;
        if (Math.abs(s * 100 - Math.round(s * 100)) < 1e-9 || Math.abs(s * 3 - Math.round(s * 3)) < 1e-9)
            out.push(s);
    }
    return out;
}
function fmtHz(hz) {
    var r = Math.round(Number(hz) * 100) / 100;
    return Number.isInteger(r) ? String(r) : r.toFixed(2).replace(/0$/, "");
}
function fmtScale(s) {
    return Number(s).toFixed(2);
}

// The arrangement as the service's set() takes it: the mirror is an id, "" for none.
function mirrorSources(list, e) {
    return list.filter(function (o) { return o.id !== e.id && o.enabled && !o.mirror; });
}
function mirroredBy(list, e) {
    return list.some(function (o) { return o.id !== e.id && o.enabled && o.mirror === e.id; });
}

// --- the card's layout (FR-003, FR-065) -------------------------------------------------------------
// The prototype's cardLayout: every arrangement is tried from the roomiest type down, and the first
// that shows everything wins; if none does, the one that loses least, and the card says what it lost.
// A card standing up (narrow) stacks the model under the name and the mode on several lines.
// Sizes are game px × k (the page's s); `measure(face, role, text)` gives a text's width in the same
// px (the card measures with its own fonts). c = { id, short, segs, tags, pos, w, h, placed }.
var FACES = {
    full: { name: 25, nameW: 700, nameLs: 1.5, model: 17, modelLs: 1, tm: 16, tmLs: 1, tmLh: 19.2, tag: 12.5, tagLs: 1, tagLh: 18.5, tagPad: 12, gap: 6, tgap: 6, nmgap: 10 },
    compact: { name: 19, nameW: 700, nameLs: 1, model: 14, modelLs: 0.5, tm: 13.5, tmLs: 0.5, tmLh: 16.2, tag: 11, tagLs: 0.5, tagLh: 15, tagPad: 8, gap: 4, tgap: 4, nmgap: 8 },
    mini: { name: 15, nameW: 700, nameLs: 0.5, model: 11.5, modelLs: 0.2, tm: 11.5, tmLs: 0.2, tmLh: 13.8, tag: 9.5, tagLs: 0.2, tagLh: 13, tagPad: 6, gap: 3, tgap: 3, nmgap: 6 }
};
var WEIGHT = { name: 100, tm: 8, seg: 4, model: 4, cut: 2, tags: 3, pos: 1 };

function flow(items, wid, gap) {
    var lines = [], run = 0, cur = [];
    items.forEach(function (it) {
        if (cur.length && run + gap + it[1] > wid) {
            lines.push(cur);
            cur = [];
            run = 0;
        }
        run += (cur.length ? gap : 0) + it[1];
        cur.push(it[0]);
    });
    if (cur.length)
        lines.push(cur);
    return lines;
}

function cardLayout(c, k, measure) {
    var w = c.w, h = c.h, placed = c.placed;
    var tabW0 = 30 * k;
    function plan(face, dots, beside) {
        var F = FACES[face];
        var L = (!placed ? 24 : dots ? 36 : 15) * k, R = w - (!placed ? 16 : dots ? 36 : 15) * k;
        var X = beside ? L + tabW0 + 8 * k : L, col = R - X, lost = [];
        var nameW = measure(face, "name", c.id);
        if (col <= 0 || nameW > col)
            return null;
        var posW = c.pos ? measure(face, "pos", c.pos) : 0;
        var corner = !!posW && !beside && L + tabW0 + 6 * k + posW <= R;
        var modelLines = null, cut = false;
        var modelW = c.short ? measure(face, "model", c.short) : 0;
        var together = !c.short || nameW + F.nmgap * k + modelW <= col;
        if (!together) {
            var words = c.short.split(" ").map(function (t) { return [t, measure(face, "model", t)]; });
            if (words.every(function (x) { return x[1] <= col; }))
                modelLines = flow(words, col, measure(face, "model", " ")).map(function (x) { return x.join(" "); });
            else if (col >= 30 * k) {
                modelLines = [c.short];
                cut = true;
                lost.push("cut");
            } else
                lost.push("model");
        }
        var sep = measure(face, "tm", " · ");
        var segs = c.segs.map(function (t) { return [t, measure(face, "tm", t)]; });
        var keptSegs = segs.filter(function (x) { return x[1] <= col; });
        if (keptSegs.length < segs.length)
            lost.push(keptSegs.length ? "seg" : "tm");
        var tagItems = c.tags.map(function (t) { return [t, measure(face, "tag", t) + F.tagPad * k]; });
        var keptTags = tagItems.filter(function (x) { return x[1] <= col; });
        if (keptTags.length < tagItems.length)
            lost.push("tags");
        var showPl = !!posW && !corner && posW <= col;
        if (posW && !corner && !showPl)
            lost.push("pos");
        var tl = keptSegs.length ? flow(keptSegs, col, sep) : [];
        var rows = keptTags.length ? flow(keptTags, col, F.tgap * k).length : 0;
        var useMl = !!modelLines, useTm = tl.length > 0, useTg = rows > 0;
        function size() {
            var hs = [F.name * k];
            if (useMl) hs.push(F.model * k * modelLines.length);
            if (useTm) hs.push(F.tmLh * k * tl.length);
            if (useTg) hs.push(F.tagLh * k * rows + F.tgap * k * (rows - 1));
            if (showPl) hs.push(13 * k);
            return hs.reduce(function (a, b) { return a + b; }, 0) + F.gap * k * (hs.length - 1);
        }
        var top0 = beside ? 8 * k : 36 * k, bot = h - 8 * k;
        function over() { return top0 + size() > bot; }
        if (over() && showPl) { showPl = false; lost.push("pos"); }
        if (over() && useTg) { useTg = false; if (lost.indexOf("tags") < 0) lost.push("tags"); }
        if (over() && useMl) { useMl = false; if (cut) lost.splice(lost.indexOf("cut"), 1); lost.push("model"); }
        if (over() && useTm) {
            useTm = false;
            lost = lost.filter(function (x) { return x !== "seg" && x !== "tm"; });
            lost.push("tm");
        }
        if (over())
            return null;
        var H = size(), top = Math.max(top0, (h - H) / 2);
        // each line with its box height (the card draws them at exactly these)
        var lines = [{ k: "tt", together: together, h: F.name * k }];
        if (useMl) lines.push({ k: "ml", lines: modelLines, h: F.model * k * modelLines.length });
        if (useTm) lines.push({ k: "tm", lines: tl.map(function (x) { return x.join(" · "); }), h: F.tmLh * k * tl.length });
        if (useTg) lines.push({ k: "tg", tags: keptTags.map(function (x) { return x[0]; }), h: F.tagLh * k * rows + F.tgap * k * (rows - 1) });
        if (showPl) lines.push({ k: "pl", h: 13 * k });
        var score = lost.reduce(function (a, x) { return a + WEIGHT[x]; }, 0);
        return { face: face, dots: dots, X: X, L: L, col: col, top: top, height: H, lines: lines, corner: corner, lost: lost, score: score };
    }
    var ORDER = placed ? [["full", true], ["compact", true], ["full", false], ["compact", false], ["mini", true], ["mini", false]]
                       : [["full", true], ["compact", true], ["mini", true]];
    var best = null;
    for (var i = 0; i < ORDER.length; i++) {
        var besides = placed ? [false] : [false, true];
        for (var j = 0; j < besides.length; j++) {
            var a = plan(ORDER[i][0], ORDER[i][1], besides[j]);
            if (a && (!best || a.score < best.score))
                best = a;
            if (best && best.score === 0)
                break;
        }
        if (best && best.score === 0)
            break;
    }
    var dots = best ? best.dots : w >= 106 * k, onlyTab = !best;
    var wee = placed && onlyTab && w < 64 * k, tw = wee ? 22 * k : tabW0;
    var L = best ? best.L : (dots ? 36 : 15) * k;
    var tabRest = onlyTab && placed ? (w - tw) / 2 : 0;
    var tabSel = onlyTab && placed ? (w - tw) / 2 : L;
    var shift = placed && best && best.dots ? 12 * k : 0;
    return {
        ok: !!best,
        face: best ? best.face : "full",
        lines: best ? best.lines : [],
        x: best ? best.X - shift : 0,          // at rest; selected, `shift` further in (the brackets push it)
        top: best ? best.top : 0,
        col: best ? best.col : 0,
        height: best ? best.height : 0,
        corner: !!(best && best.corner),
        lost: best ? best.lost : ["name", "model", "tm", "tags", "pos"],
        nodots: placed && !dots,
        wee: wee,
        tabW: tw,
        tabRest: tabRest,
        tabSel: tabSel,
        shift: shift,
        posShift: placed && dots ? -26 * k : 0,
        posRight: (placed && !dots ? 15 : 10) * k,
        inset: (placed && dots ? 36 : placed ? 15 : 16) * k,
        key: best ? JSON.stringify([best.face, best.lines]) : ""        // same words in the same type: no fade, it rides along
    };
}
