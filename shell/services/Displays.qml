pragma Singleton

import QtQuick
import Quickshell
import "../strings"
import "compositor/displays.js" as DisplaysJs

// spec 018: the DISPLAYS tab's service (plan.md §3, data-model.md "O rascunho da aba"). It knows nothing
// of Hyprland: the screens, the set and the trial come from the adapter (Compositor.displays), and every
// request goes back through it. The page only draws this.
//
// FROZEN INTERFACE (front 0, T007): front B draws against it, front C makes it real. A new member goes
// through whoever coordinates.
//   screens   [Screen]  Compositor.displays.screens numbered (FR-004: the built-in one first, then by
//                       description, then by port), each + { number, label, flags: ["MAIN", "CONFIG",
//                       "90°"|"180°"|"270°", "OFF", "MIRROR"] }
//   screenSet { key, ids, label }   the set of screens (label: the header's "eDP-1 + DELL P2425HE"); `set`
//             in the dump (the name `set` is the function below)
//   main      id of the main screen ("" = none saved)
//   draft     { screens: { [id]: { enabled, mode: { w, h, hz }, scale, transform, x, y, mirror } }, main }
//             only what changed and isn't applied
//   dirty     int, the plate's "N CHANGES NOT APPLIED"
//   messages  [{ kind: "info"|"warn"|"error"|"ok", text }]
//   trial     the compositor's trial ({ remaining_ms, ms, … }) or null
//   drift     [{ id, field, asked, got }] (FR-030; front C)
//   available, reason, applyReason   Apply's state (FR-027)
//   watching  the tab is on screen: re-read every 1 s (FR-052)
//   set(id, field, value) → "ok" | "error: …"     a change in the draft, as a key would make
//   apply(), keep(), revert(), discard(), forgetSet(), identify() → "ok" | "error: …"
//   dump(page) → the `displays dump` object (contracts/ipc.md); `page` adds focus, dimmed, geometry, lost
//
// Added by front C (T030), for the page (front B can use them; nothing above changed meaning):
//   planned        the numbered screens as they will be after Apply: the draft over the live values,
//                  with the collage (FR-015) in the positions and lw, lh recomputed
//   layout         { overlaps: [[id, id]], loose: [id] } of the planned screens that are on (FR-014)
//   optionsOf(id)  what the screen's rows offer and why one is dimmed (FR-006 to FR-010, FR-013,
//                  FR-053): { resolutions: ["WxH"], rates: ["WxH@Hz"] (of the planned resolution),
//                  scales: [n], orientations: [0..3], mirrors: [id], dimmed: { field: reason } }
//   scalesFor(w, h)  the scales that give whole pixels at w × h (FR-008)
//   trialReadAt    when `trial` was read (ms): the dialog counts from remaining_ms − (now − trialReadAt)
//   mainLive       where the main is now: the saved one, or the screen workspace 1 is on (FR-053)
// The rules: the draft holds only what differs from the live values; a change to the scale, the mode,
// the orientation, Screen or Mirror glues the screens again (FR-015); only extend and mirror, no chain
// (FR-012, FR-013); the last screen on can't go off (FR-010), unless one mirrors it and stays on as a
// normal screen (US3.9); Apply sends the draft as one trial
// (FR-018), reads the screens again 1 s later and reverts at once when a mode didn't take (FR-026);
// drift compares what was asked (the trial's, or what is saved) with what holds (FR-030) and never
// applies anything (FR-031); a screen that comes or goes, or a change from outside, with changes not
// applied drops them with a message (FR-051, FR-052).
Singleton {
    id: root

    readonly property var status: Compositor.displays
    readonly property bool supported: Compositor.supports("monitorSet")
    readonly property bool available: supported && status.available === true
    readonly property string reason: available ? "" : (Strings.displays.reasons[supported ? (status.reason || "missing") : "none"] ?? Strings.displays.reasons.missing)
    readonly property string applyReason: available ? "" : reason
    property bool watching: false
    onWatchingChanged: {
        // A set that changed while the tab was closed is no screen coming or going "with the tab open" (FR-051): the
        // first read on opening only notes the set (fix of 15.11: with the tab closed the status comes from the
        // compositor side's file now, so lastKey can be from a read made minutes before).
        if (watching) {
            lastKey = "";
            lastSig = "";
        }
        Compositor.displaysWatching = watching;
        if (watching)
            Compositor.refreshDisplays();
    }

    // --- the screens, numbered (FR-004) ---------------------------------------------------------------
    function rotationMark(transform: int): string {
        const r = (Number(transform) || 0) & 3;
        return r === 0 ? "" : Strings.displays.rotations[r];
    }
    function sortScreens(list: var): var {
        const out = list.slice();
        out.sort((a, b) => {
            if (a.embedded !== b.embedded)
                return a.embedded ? -1 : 1;
            const da = String(a.description || "~"), db = String(b.description || "~");
            if (da !== db)
                return da < db ? -1 : 1;
            return a.name < b.name ? -1 : a.name > b.name ? 1 : 0;
        });
        return out;
    }
    function flagsOf(sc: var, main: string): var {
        const flags = [];
        if (sc.id === main)
            flags.push("MAIN");
        if (sc.fileRule)
            flags.push("CONFIG");
        const rot = rotationMark(sc.transform);
        if (rot !== "")
            flags.push(rot);
        if (!sc.enabled)
            flags.push("OFF");
        if (sc.mirrorOf)
            flags.push("MIRROR");
        return flags;
    }
    // The live screens, numbered; the marks are the planned ones (the main can move with the draft).
    readonly property var liveScreens: sortScreens(status.screens ?? [])
    readonly property var screens: {
        const main = mainId;
        return liveScreens.map((sc, i) => Object.assign({}, sc, { number: i + 1, label: labelOf(sc), flags: flagsOf(sc, main) }));
    }
    // The card's second name: the model, "Built-in" for the embedded one, or the port.
    function labelOf(sc: var): string {
        if (sc.embedded)
            return Strings.displays.builtIn;
        return String(sc.model || sc.description || sc.name);
    }
    readonly property var screenSet: ({
        key: status.set?.key ?? "",
        ids: status.set?.ids ?? [],
        label: liveScreens.map(sc => sc.embedded ? sc.name : (sc.model || sc.name)).join(" + ")
    })
    function screenById(id: string): var {
        return screens.find(sc => sc.id === id) ?? null;
    }
    function liveById(id: string): var {
        return liveScreens.find(sc => sc.id === id) ?? null;
    }
    function liveByName(name: string): var {
        return liveScreens.find(sc => sc.name === name) ?? null;
    }

    // --- the main screen (FR-053) ------------------------------------------------------------------------
    // Where it is now: the one saved for the set, or the screen workspace 1 is on.
    readonly property string mainLive: {
        if (status.main)
            return String(status.main);
        const ws = (Compositor.workspaceList ?? []).find(w => Number(w.index) === 1);
        const sc = ws ? liveByName(String(ws.monitor)) : null;
        return sc ? sc.id : "";
    }
    // The planned one: the draft's, else the live one; never off nor a mirror: then the first screen on.
    readonly property string mainId: {
        const want = String(draft.main || mainLive || "");
        const on = plannedRaw.filter(p => p.enabled && !p.mirrorOf);
        if (want === "")
            return "";
        if (on.some(p => p.id === want))
            return want;
        return on.length > 0 ? on[0].id : "";
    }
    readonly property bool mainChanged: mainId !== "" && mainId !== mainLive && (draft.main !== "" || status.main !== "")

    // --- valid values (FR-006 to FR-010) ----------------------------------------------------------------
    readonly property var scaleCandidates: [1, 1.2, 1.25, 1.5, 1.6, 1.75, 1.8, 2, 2.25, 2.4, 2.5, 3]
    function whole(v: real): bool {
        return Math.abs(v - Math.round(v)) < 0.001;
    }
    function scalesFor(w: int, h: int): var {
        return scaleCandidates.filter(s => whole(w / s) && whole(h / s));
    }
    function sameScale(a: real, b: real): bool {
        return Math.abs(Number(a) - Number(b)) <= 1 / 240;
    }
    function sameHz(a: real, b: real): bool {
        return Math.abs(Number(a) - Number(b)) <= 0.1;
    }
    function modeKey(m: var): string {
        return `${m.w}x${m.h}@${Number(Number(m.hz).toFixed(3))}`;
    }
    function resolutionsOf(sc: var): var {
        const out = [];
        for (const m of sc.modes ?? [])
            if (!out.includes(`${m.w}x${m.h}`))
                out.push(`${m.w}x${m.h}`);
        return out;
    }
    function ratesOf(sc: var, w: int, h: int): var {
        return (sc.modes ?? []).filter(m => m.w === w && m.h === h).map(m => m.hz).sort((a, b) => b - a);
    }
    // { mode, note } for "WxH" or "WxH@Hz" on a screen (FR-007): a rate from the list, exact; with no rate,
    // the planned one if that resolution has it, else the highest. null with `error` when not offered.
    function pickMode(sc: var, planned: var, value: string): var {
        const m = /^(\d+)x(\d+)(?:@([\d.]+))?$/.exec(String(value));
        if (!m)
            return { error: "error: a mode is WxH@Hz (or WxH)" };
        const w = Number(m[1]), h = Number(m[2]);
        const cur = planned.mode;
        const rates = ratesOf(sc, w, h);
        if (rates.length === 0) {
            // not in the list: only the mode in use, as it is (FR-006)
            if (w === sc.mode.w && h === sc.mode.h && (m[3] === undefined || sameHz(Number(m[3]), sc.mode.hz)))
                return { mode: { w: w, h: h, hz: sc.mode.hz } };
            return { error: (sc.modes ?? []).length === 0 ? `error: ${Strings.displays.noModes}` : `error: ${sc.name} doesn't offer ${w}x${h}` };
        }
        if (m[3] !== undefined) {
            const hz = rates.find(r => sameHz(r, Number(m[3])) && Math.abs(r - Number(m[3])) < 0.01) ?? rates.find(r => sameHz(r, Number(m[3])));
            if (hz === undefined)
                return { error: `error: ${sc.name} doesn't offer ${Number(m[3])} Hz at ${w}x${h}` };
            return { mode: { w: w, h: h, hz: hz } };
        }
        const keep = rates.find(r => sameHz(r, cur.hz));
        return { mode: { w: w, h: h, hz: keep !== undefined ? keep : rates[0] } };
    }
    // What the rows offer, and why one is dimmed (the texts are Strings.displays').
    function optionsOf(id: string): var {
        const sc = liveById(id), p = plannedById(id);
        if (!sc || !p)
            return null;
        const D = Strings.displays;
        const on = plannedRaw.filter(x => x.enabled && !x.mirrorOf);
        const dimmed = {};
        if (!available)
            dimmed.all = applyReason;
        if ((sc.modes ?? []).length === 0) {
            dimmed.resolution = D.noModes;
            dimmed.refresh = D.noModes;
        }
        const mirroredBy = plannedRaw.filter(x => x.mirrorOf === p.name);
        // US3.9: with a mirror of it, the source can go off (the mirror becomes a normal screen)
        if (on.length === 1 && on[0].id === id && mirroredBy.length === 0)
            dimmed.screen = D.lastOn;
        if (mirroredBy.length > 0)
            dimmed.mirror = D.mirroredCantMirror;
        if (!p.enabled || p.mirrorOf) {
            for (const f of ["resolution", "refresh", "scale", "orientation", "main"])
                dimmed[f] = D.offOrMirroring;
        }
        const res = resolutionsOf(sc);
        const curRes = `${p.mode.w}x${p.mode.h}`;
        if (!res.includes(curRes))
            res.push(curRes);                      // in use, off the list: as it is (FR-006)
        let rates = ratesOf(sc, p.mode.w, p.mode.h);
        if (rates.length === 0)
            rates = [p.mode.hz];
        const scales = scalesFor(p.mode.w, p.mode.h);
        if (!scales.some(s => sameScale(s, p.scale)))
            scales.push(p.scale);                  // in use, off the list: as it is (US1.4)
        scales.sort((a, b) => a - b);
        return {
            resolutions: res,
            rates: rates.map(hz => `${p.mode.w}x${p.mode.h}@${Number(hz.toFixed(3))}`),
            scales: scales,
            orientations: [0, 1, 2, 3],
            mirrors: mirroredBy.length > 0 ? [] : on.filter(x => x.id !== id).map(x => x.id),
            dimmed: dimmed
        };
    }

    // --- the draft (FR-017) and the plan ---------------------------------------------------------------
    property var draft: ({ screens: {}, main: "" })
    readonly property var fieldsOf: ["enabled", "mode", "scale", "transform", "x", "y", "mirror"]
    // One screen as it will be: the draft over the live values (mirror as the source's name).
    function planOne(sc: var, d: var): var {
        const p = Object.assign({}, sc);
        if (d.enabled !== undefined)
            p.enabled = d.enabled;
        if (d.mode !== undefined)
            p.mode = { w: d.mode.w, h: d.mode.h, hz: d.mode.hz };
        if (d.scale !== undefined)
            p.scale = d.scale;
        if (d.transform !== undefined)
            p.transform = d.transform;
        if (d.x !== undefined)
            p.x = d.x;
        if (d.y !== undefined)
            p.y = d.y;
        if (d.mirror !== undefined)
            p.mirrorOf = d.mirror === "" ? "" : (liveById(d.mirror)?.name ?? d.mirror);
        const size = DisplaysJs.logical(p.mode.w, p.mode.h, p.scale, p.transform);
        p.lw = size.lw;
        p.lh = size.lh;
        return p;
    }
    function planOf(d: var): var {
        return liveScreens.map(sc => planOne(sc, d.screens[sc.id] ?? {}));
    }
    readonly property var plannedRaw: planOf(draft)
    function plannedById(id: string): var {
        return plannedRaw.find(p => p.id === id) ?? null;
    }
    readonly property var planned: {
        const main = mainId;
        return plannedRaw.map((p, i) => Object.assign({}, p, { number: i + 1, label: labelOf(p), flags: flagsOf(p, main) }));
    }
    function overlap(a: var, b: var): bool {
        return a.x < b.x + b.lw && b.x < a.x + a.lw && a.y < b.y + b.lh && b.y < a.y + a.lh;
    }
    function touching(a: var, b: var): bool {
        const sideX = (a.x + a.lw === b.x || b.x + b.lw === a.x) && a.y < b.y + b.lh && b.y < a.y + a.lh;
        const sideY = (a.y + a.lh === b.y || b.y + b.lh === a.y) && a.x < b.x + b.lw && b.x < a.x + a.lw;
        return sideX || sideY;
    }
    function layoutOf(list: var): var {
        const on = list.filter(p => p.enabled && !p.mirrorOf);
        const overlaps = [], loose = [];
        for (let i = 0; i < on.length; i++)
            for (let j = i + 1; j < on.length; j++)
                if (overlap(on[i], on[j]))
                    overlaps.push([on[i].id, on[j].id]);
        if (on.length > 1)
            for (const a of on)
                if (!on.some(b => b !== a && touching(a, b)))
                    loose.push(a.id);
        return { overlaps: overlaps, loose: loose };
    }
    readonly property var layout: layoutOf(plannedRaw)

    // FR-015: glue the screens that are on again, in logical px. `before` is the plan before the change
    // (the old places and sizes), `after` the plan with it. Order by the old x, then y; each screen keeps
    // the side of the screen it touched (right of it, or under, or over it), at the same offset along that
    // edge as far as it fits; one that touched none (newly on, or out of a mirror) goes to the right. The
    // smallest position is 0,0. If that still overlaps (an odd old layout), one row by the old order.
    function collage(before: var, after: var): var {
        const old = {};
        for (const b of before)
            if (b.enabled && !b.mirrorOf)
                old[b.id] = b;
        const on = after.filter(p => p.enabled && !p.mirrorOf);
        const order = on.slice().sort((a, b) => {
            const oa = old[a.id], ob = old[b.id];
            if (!!oa !== !!ob)
                return oa ? -1 : 1;
            if (!oa)
                return 0;
            return oa.x !== ob.x ? oa.x - ob.x : oa.y - ob.y;
        });
        const placed = [], pos = {};
        const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
        for (const s of order) {
            const o = old[s.id];
            let x = null, y = null;
            if (o && placed.length > 0) {
                for (const a of placed) {
                    const oa = old[a.id];
                    if (!oa)
                        continue;
                    const vert = o.y < oa.y + oa.lh && oa.y < o.y + o.lh;
                    const horz = o.x < oa.x + oa.lw && oa.x < o.x + o.lw;
                    if (Math.abs(o.x - (oa.x + oa.lw)) <= 1 && vert) {
                        x = pos[a.id].x + a.lw;
                        y = clamp(pos[a.id].y + (o.y - oa.y), pos[a.id].y - s.lh + 1, pos[a.id].y + a.lh - 1);
                    } else if (Math.abs(o.y - (oa.y + oa.lh)) <= 1 && horz) {
                        y = pos[a.id].y + a.lh;
                        x = clamp(pos[a.id].x + (o.x - oa.x), pos[a.id].x - s.lw + 1, pos[a.id].x + a.lw - 1);
                    } else if (Math.abs(oa.y - (o.y + o.lh)) <= 1 && horz) {
                        y = pos[a.id].y - s.lh;
                        x = clamp(pos[a.id].x + (o.x - oa.x), pos[a.id].x - s.lw + 1, pos[a.id].x + a.lw - 1);
                    }
                    if (x !== null)
                        break;
                }
            } else if (o) {
                x = 0;
                y = 0;
            }
            if (x === null) {
                // touched nothing: to the right of everything placed, at the top
                x = placed.reduce((m, a) => Math.max(m, pos[a.id].x + a.lw), 0);
                y = placed.length > 0 ? placed.reduce((m, a) => Math.min(m, pos[a.id].y), Infinity) : 0;
            }
            pos[s.id] = { x: x, y: y };
            placed.push(s);
        }
        let rects = on.map(p => ({ id: p.id, x: pos[p.id].x, y: pos[p.id].y, lw: p.lw, lh: p.lh, enabled: true, mirrorOf: "" }));
        if (layoutOf(rects).overlaps.length > 0) {
            let cx = 0;
            for (const s of order) {
                pos[s.id] = { x: cx, y: 0 };
                cx += s.lw;
            }
            rects = on.map(p => ({ id: p.id, x: pos[p.id].x, y: pos[p.id].y }));
        }
        const minX = rects.reduce((m, r) => Math.min(m, r.x), Infinity), minY = rects.reduce((m, r) => Math.min(m, r.y), Infinity);
        const out = {};
        for (const r of rects)
            out[r.id] = { x: r.x - (Number.isFinite(minX) ? minX : 0), y: r.y - (Number.isFinite(minY) ? minY : 0) };
        return out;
    }
    // Only what differs from the live values stays in the draft.
    function normalized(screensDraft: var): var {
        const out = {};
        for (const id of Object.keys(screensDraft)) {
            const sc = liveById(id);
            if (!sc)
                continue;
            const d = screensDraft[id], keep = {};
            for (const f of Object.keys(d)) {
                const v = d[f];
                let same = false;
                if (f === "enabled")
                    same = v === sc.enabled;
                else if (f === "mode")
                    same = v.w === sc.mode.w && v.h === sc.mode.h && sameHz(v.hz, sc.mode.hz) && Math.abs(v.hz - sc.mode.hz) < 0.001;
                else if (f === "scale")
                    same = sameScale(v, sc.scale);
                else if (f === "transform")
                    same = v === sc.transform;
                else if (f === "x")
                    same = v === sc.x;
                else if (f === "y")
                    same = v === sc.y;
                else if (f === "mirror")
                    same = (v === "" ? "" : (liveById(v)?.name ?? v)) === (sc.mirrorOf || "");
                if (!same)
                    keep[f] = v;
            }
            // a position only counts for a screen that is on and not mirroring
            const p = planOne(sc, keep);
            if (!p.enabled || p.mirrorOf) {
                delete keep.x;
                delete keep.y;
            }
            if (Object.keys(keep).length > 0)
                out[id] = keep;
        }
        return out;
    }
    readonly property int dirty: {
        let n = 0;
        for (const id of Object.keys(draft.screens)) {
            const d = draft.screens[id];
            n += Object.keys(d).filter(f => f !== "x" && f !== "y").length;
            if (d.x !== undefined || d.y !== undefined)
                n += 1;                            // a position is one change
        }
        return n + (mainChanged ? 1 : 0);
    }
    property var events: []
    function say(kind: string, text: string): void {
        events = events.concat([{ kind: kind, text: text, at: Date.now() }]).slice(-4);
    }
    // What the tab says: what stays true while it holds (the state file, twins, a substitute mode,
    // drift), then the last events.
    readonly property var messages: {
        const D = Strings.displays, out = [];
        if (status.stateFile === "unreadable")
            out.push({ kind: "warn", text: D.unreadableState });
        else if (String(status.stateError ?? "").startsWith("newer"))
            out.push({ kind: "warn", text: D.newerState });
        const twins = liveScreens.filter(sc => String(sc.id).includes("@"));
        if (twins.length > 1)
            out.push({ kind: "info", text: D.twins.arg(twins[0].name).arg(twins[1].name) });
        for (const sc of liveScreens)
            if (sc.substitute)
                out.push({ kind: "warn", text: D.substitute.arg(sc.name).arg(String(sc.substitute.asked ?? "")).arg(String(sc.substitute.using ?? "")) });
        for (const d of drift)
            out.push({ kind: "warn", text: driftText(d) });
        return out.concat(events.map(e => ({ kind: e.kind, text: e.text })));
    }

    // A change, as a key would make it. Values: enabled true|false; mode "WxH@Hz" (or "WxH": the rate
    // stays if that resolution has it, else the highest); scale, x, y numbers; transform 0–3 (the flip
    // of the file stays) or 0–7; mirror an id or "" / "none"; field "main" with id = the new main screen.
    function set(id: string, field: string, value: var): string {
        const sc = liveById(id);
        if (!sc)
            return `error: unknown screen ${id}`;
        const D = Strings.displays;
        const before = plannedRaw;
        const p = plannedById(id);
        if (field === "main") {
            if (!p.enabled || p.mirrorOf)
                return `error: ${D.offOrMirroring}`;
            draft = { screens: draft.screens, main: id === mainLive ? "" : id };
            return "ok";
        }
        if (!fieldsOf.includes(field))
            return `error: unknown field ${field} (${fieldsOf.join(", ")}, main)`;
        const next = Object.assign({}, draft.screens);
        const mine = Object.assign({}, next[id] ?? {});
        let glue = true;
        let note = "";
        const others = before.filter(x => x.id !== id && x.enabled && !x.mirrorOf);
        if (field === "enabled") {
            const v = value === true || value === "true" || value === "on";
            // US3.9: a screen mirroring this one stays on as a normal screen, so it counts
            const mirrors = before.some(x => x.mirrorOf === p.name && x.enabled);
            if (!v && p.enabled && !p.mirrorOf && others.length === 0 && !mirrors)
                return `error: ${D.lastOn}`;
            mine.enabled = v;
            if (!v) {
                // FR-013: a screen mirroring this one becomes a normal screen, glued
                for (const x of before)
                    if (x.mirrorOf === p.name)
                        next[x.id] = Object.assign({}, next[x.id] ?? {}, { mirror: "", enabled: true });
            }
        } else if (field === "mode") {
            if (!p.enabled || p.mirrorOf)
                return `error: ${D.offOrMirroring}`;
            const r = pickMode(sc, p, String(value));
            if (r.error)
                return r.error;
            mine.mode = r.mode;
            // FR-008: a scale the new resolution can't take goes to the nearest one it can
            if (r.mode.w !== p.mode.w || r.mode.h !== p.mode.h) {
                const ok = scalesFor(r.mode.w, r.mode.h);
                if (ok.length > 0 && !ok.some(s => sameScale(s, p.scale))) {
                    const near = ok.reduce((b, s) => Math.abs(s - p.scale) < Math.abs(b - p.scale) ? s : b, ok[0]);
                    mine.scale = near;
                    note = D.scaleMoved.arg(`${near.toFixed(2)}×`).arg(`${Number(p.scale).toFixed(2)}×`).arg(r.mode.w).arg(r.mode.h);
                }
            }
        } else if (field === "scale") {
            if (!p.enabled || p.mirrorOf)
                return `error: ${D.offOrMirroring}`;
            const v = Number(value);
            if (!Number.isFinite(v) || v <= 0)
                return "error: scale is a number";
            const ok = scalesFor(p.mode.w, p.mode.h);
            const s = ok.find(x => sameScale(x, v)) ?? (sameScale(v, sc.scale) ? sc.scale : undefined);
            if (s === undefined)
                return `error:${D.scaleNotOffered.arg(Number(v.toFixed(2))).arg(p.mode.w)}`;
            mine.scale = s;
        } else if (field === "transform") {
            if (!p.enabled || p.mirrorOf)
                return `error: ${D.offOrMirroring}`;
            const v = Number(value);
            if (!Number.isInteger(v) || v < 0 || v > 7)
                return "error: transform is 0 to 7";
            mine.transform = v < 4 ? ((sc.transform & 4) | v) : v;      // the file's flip stays
        } else if (field === "mirror") {
            const src = String(value === "none" ? "" : value);
            if (src !== "") {
                const sp = plannedById(src);
                if (!sp)
                    return `error: unknown screen ${src}`;
                if (src === id)
                    return "error: a screen can't mirror itself";
                if (before.some(x => x.mirrorOf === p.name))
                    return `error: ${D.mirroredCantMirror}`;
                if (!sp.enabled || sp.mirrorOf)
                    return `error: ${D.offOrMirroring}`;
                if (p.enabled && !p.mirrorOf && others.length === 0)
                    return `error: ${D.lastOn}`;
                mine.enabled = true;
            }
            mine.mirror = src;
        } else {
            // x, y: a place on the map (the page snaps it); no glue
            const v = Number(value);
            if (!Number.isFinite(v))
                return `error: ${field} is a number`;
            if (!p.enabled || p.mirrorOf)
                return `error: ${D.onlyOnHavePlace}`;
            mine[field] = Math.round(v);
            glue = false;
        }
        next[id] = mine;
        let d = { screens: next, main: draft.main };
        if (glue) {
            const after = planOf(d);
            const pos = collage(before, after);
            for (const pid of Object.keys(pos)) {
                const e = Object.assign({}, d.screens[pid] ?? {});
                e.x = pos[pid].x;
                e.y = pos[pid].y;
                d.screens[pid] = e;
            }
        }
        d = { screens: normalized(d.screens), main: d.main };
        draft = d;
        if (note !== "")
            say("info", note);
        return "ok";
    }
    function discard(): string {
        draft = { screens: {}, main: "" };
        return "ok";
    }

    // --- Apply, Keep, Revert, Forget (FR-018 to FR-029) -------------------------------------------------
    property bool applying: false
    property string pendingOp: ""                // the request on its way: try, keep, revert, forget, refused
    property double quietUntil: 0                // our own changes are arriving until then (FR-052)
    property var lastArrangement: null
    property var lastDraftNames: []
    property double trialReadAt: 0
    // The draft as the compositor side's arrangement: by port, in its fields.
    function arrangement(): var {
        const out = {};
        for (const id of Object.keys(draft.screens)) {
            const sc = liveById(id), p = plannedById(id);
            if (!sc)
                continue;
            const d = draft.screens[id], f = {};
            if (d.enabled !== undefined)
                f.disabled = !d.enabled;
            if (d.mode)
                f.mode = DisplaysJs.modeText(d.mode);
            if (d.scale !== undefined)
                f.scale = d.scale;
            if (d.transform !== undefined)
                f.transform = d.transform;
            if (d.x !== undefined || d.y !== undefined)
                f.position = `${Math.round(p.x)}x${Math.round(p.y)}`;
            if (d.mirror !== undefined)
                f.mirror = d.mirror === "" ? "none" : (liveById(d.mirror)?.name ?? d.mirror);
            out[sc.name] = f;
        }
        // The whole arrangement (FR-018): every screen that is on goes with its place, so a rule of the
        // person's with `position = "auto"` can't push a screen that didn't move somewhere else.
        if (Object.keys(out).length > 0)
            for (const p of plannedRaw)
                if (p.enabled && !p.mirrorOf)
                    out[p.name] = Object.assign(out[p.name] ?? {}, { position: `${Math.round(p.x)}x${Math.round(p.y)}` });
        const a = { screens: out };
        if (mainChanged)
            a.main = plannedById(mainId)?.name ?? "";
        return a;
    }
    function apply(): string {
        const D = Strings.displays;
        if (!available)
            return `error: ${applyReason}`;
        if (dirty === 0)
            return `error: ${D.nothingToApply}`;
        if (layout.overlaps.length > 0)
            return `error: ${D.overlap}`;
        if (!plannedRaw.some(p => p.enabled && !p.mirrorOf))
            return `error: ${D.lastOn}`;
        const a = arrangement();
        applying = true;
        pendingOp = "try";
        lastArrangement = a;
        lastDraftNames = Object.keys(draft.screens).map(id => liveById(id)?.name ?? "");
        quietUntil = Date.now() + 4000;
        Compositor.displaysTry(a, trialMs);
        return "ok";
    }
    readonly property int trialMs: 15000
    function keep(): string {
        if (!trial)
            return "error: no trial";
        pendingOp = "keep";
        quietUntil = Date.now() + 3000;
        Compositor.displaysKeep();
        return "ok";
    }
    function revert(): string {
        if (!trial)
            return "error: no trial";
        pendingOp = "revert";
        quietUntil = Date.now() + 3000;
        Compositor.displaysRevert();
        return "ok";
    }
    function forgetSet(): string {
        if (!available)
            return `error: ${applyReason}`;
        if (!liveScreens.some(sc => sc.saved) && !status.main)
            return `error: ${Strings.displays.nothingSaved}`;
        pendingOp = "forget";
        quietUntil = Date.now() + 4000;
        Compositor.displaysForgetSet();
        return "ok";
    }
    readonly property var trial: status.trial ?? null
    Connections {
        target: Compositor
        function onDisplaysDone(op: string, ok: bool, text: string): void {
            const D = Strings.displays;
            const was = root.pendingOp;
            root.pendingOp = "";
            root.quietUntil = Date.now() + 2500;
            if (op === "try") {
                root.applying = false;
                if (ok) {
                    root.draft = { screens: {}, main: "" };
                    root.settleAt = Date.now() + 1000;
                    if (was !== "forget")
                        modeCheck.restart();         // FR-026: read again 1 s after Apply
                } else {
                    root.say("error", text);
                }
            } else if (op === "forget") {
                if (!ok)
                    root.say("error", text);
                else
                    root.settleAt = Date.now() + 1000;
            } else if (op === "keep") {
                root.lastTrial = null;
                if (ok) {
                    const conf = root.liveScreens.filter(sc => sc.fileRule && root.lastDraftNames.includes(sc.name));
                    root.say("ok", conf.length > 0 ? D.keptConfig.arg(root.screenSet.label).arg(conf[0].name) : D.kept.arg(root.screenSet.label));
                } else if (text.indexOf("no trial") >= 0) {
                    root.say("warn", D.keepTooLate);
                } else {
                    root.say("error", D.notSaved.arg(text.replace(/^error: (not saved: )?/, "")));
                }
            } else if (op === "revert") {
                root.lastTrial = null;
                root.settleAt = Date.now() + 1200;
                if (ok && was !== "refused")
                    root.say("info", D.reverted);
                else if (!ok && text.indexOf("no trial") < 0)
                    root.say("error", text);
            } else if (!ok) {
                root.say("error", text);
            }
            Compositor.refreshDisplays();
        }
    }
    // FR-026: 1 s after Apply, a mode that didn't take reverts the trial at once and says which.
    Timer {
        id: modeCheck
        interval: 1000
        onTriggered: {
            root.modeCheckPending = true;
            Compositor.refreshDisplays();
        }
    }
    property bool modeCheckPending: false
    function refusedText(name: string, mode: string): string {
        const m = DisplaysJs.parseMode(mode);
        return m ? Strings.displays.refused.arg(name).arg(m.w).arg(m.h).arg(Number(m.hz.toFixed(2))) : Strings.displays.reverted;
    }
    function checkModes(live: var, t: var): void {
        modeCheckPending = false;
        const a = lastArrangement?.screens ?? {};
        if (!t)
            return;
        for (const name of Object.keys(a)) {
            const f = a[name], sc = live.find(x => x.name === name);
            if (!sc || !f.mode || f.disabled === true || (f.mirror && f.mirror !== "none"))
                continue;
            const m = DisplaysJs.parseMode(f.mode);
            if (!m || /^(preferred|highres|highrr)$/.test(f.mode))
                continue;
            if (sc.mode.w !== m.w || sc.mode.h !== m.h || !sameHz(sc.mode.hz, m.hz)) {
                pendingOp = "refused";
                quietUntil = Date.now() + 3000;
                Compositor.displaysRevert();
                say("error", refusedText(name, f.mode));
                return;
            }
        }
    }

    // --- drift (FR-030, FR-031) ---------------------------------------------------------------------------
    // What was asked of each screen that is on: what the menu saved for it in this set, with the trial's
    // fields over it while one counts. Compared with what holds once things settled; the tab only says.
    property double settleAt: 0
    property double clock: 0
    Timer {
        interval: 500
        repeat: true
        running: root.supported && (root.watching || root.trial !== null || root.settleAt > root.clock)
        onTriggered: root.clock = Date.now()
    }
    function askedOf(sc: var): var {
        const a = {};
        const sv = sc.saved ?? {};
        for (const k of ["mode", "scale", "position", "transform", "disabled", "mirror"])
            if (sv[k] !== undefined)
                a[k] = sv[k];
        if (sc.substitute && sc.substitute.using)
            a.mode = sc.substitute.using;
        const ta = trial && trial.arrangement ? trial.arrangement : {};
        const t = ta[sc.name];
        if (t)
            for (const k of Object.keys(t))
                a[k] = t[k];
        return a;
    }
    function driftOf(sc: var): var {
        const a = askedOf(sc), out = [];
        if (!sc.enabled || sc.mirrorOf || a.disabled === true || (a.mirror && a.mirror !== "none"))
            return out;
        if (typeof a.mode === "string" && !/^(preferred|highres|highrr)/.test(a.mode)) {
            const m = DisplaysJs.parseMode(a.mode);
            if (m && (m.w !== sc.mode.w || m.h !== sc.mode.h || (m.hz > 0 && !sameHz(m.hz, sc.mode.hz))))
                out.push({ id: sc.id, field: "mode", asked: modeKey(m), got: modeKey(sc.mode) });
        }
        if (typeof a.scale === "number" && !sameScale(a.scale, sc.scale))
            out.push({ id: sc.id, field: "scale", asked: a.scale, got: sc.scale });
        if (typeof a.position === "string") {
            const p = /^(-?\d+)x(-?\d+)$/.exec(a.position);
            if (p && (Number(p[1]) !== sc.x || Number(p[2]) !== sc.y))
                out.push({ id: sc.id, field: "position", asked: `${p[1]},${p[2]}`, got: `${sc.x},${sc.y}` });
        }
        if (typeof a.transform === "number" && a.transform !== sc.transform)
            out.push({ id: sc.id, field: "transform", asked: a.transform, got: sc.transform });
        return out;
    }
    readonly property var drift: {
        void clock;
        if (!available || applying || pendingOp !== "" || Date.now() < settleAt)
            return [];
        let out = [];
        for (const sc of liveScreens)
            out = out.concat(driftOf(sc));
        return out;
    }
    function driftValue(field: string, v: var): string {
        const D = Strings.displays;
        if (field === "scale")
            return D.scaleValue.arg(Number(v).toFixed(2));
        if (field === "transform")
            return D.orientations[(Number(v) || 0) & 3];
        if (field === "mode") {
            const m = DisplaysJs.parseMode(v);
            return m ? D.cardMode.arg(m.w).arg(m.h).arg(Number(m.hz.toFixed(2))).arg("").replace(/ · ×$/, "") : String(v);
        }
        return String(v);
    }
    function driftText(d: var): string {
        const D = Strings.displays, sc = liveById(d.id);
        return D.drift.arg(sc?.name ?? d.id).arg(D.driftFields[d.field] ?? d.field).arg(driftValue(d.field, d.got)).arg(driftValue(d.field, d.asked));
    }
    // The log says it too (fix of 15.11: the owner's arrangement didn't hold and shell.log said nothing). Once per
    // change of the drift, and only a drift that still holds 2 s later (right after a Keep the status read can still be
    // the one from before it; with the tab on screen a fresh read is asked), never while an Apply is on its way.
    property string driftLogged: ""
    property string driftSeen: ""
    // (With the tab closed the status comes from the compositor side's file, rewritten after every restore and screen
    // move: the adapter's job, no read asked from here then.)
    function driftSig(): string {
        return drift.map(d => `${d.id}|${d.field}|${d.asked}|${d.got}`).join(";");
    }
    function driftQuiet(): bool {
        return !available || applying || pendingOp !== "" || Date.now() < settleAt;
    }
    onDriftChanged: {
        if (driftQuiet())
            return;
        const sig = driftSig();
        if (sig === driftLogged) {
            driftConfirm.stop();
            return;
        }
        if (sig === driftSeen && driftConfirm.running)
            return;                        // (every read makes a new drift array: one confirm per change)
        driftSeen = sig;
        driftConfirm.restart();
        if (watching)
            Compositor.refreshDisplays();      // (closed: `repl` would empty configerrors; the file is the fresh read)
    }
    Timer {
        id: driftConfirm
        interval: 2000
        onTriggered: {
            const sig = root.driftSig();
            if (root.driftQuiet() || sig !== root.driftSeen || sig === root.driftLogged)
                return;
            const had = root.driftLogged !== "";
            root.driftLogged = sig;
            if (root.drift.length === 0) {
                if (had)
                    console.info("displays: the kept arrangement holds again");
                return;
            }
            for (const d of root.drift)
                console.info(`displays: the kept arrangement didn't hold: ${root.driftText(d)}`);
        }
    }

    // --- screens coming and going, changes from outside (FR-051, FR-052) -----------------------------------
    property string lastKey: ""
    property string lastSig: ""
    property var lastNames: []
    property var lastTrial: null
    property var lastRevertSeen: null           // the last lastRevert told (null until the first read)
    function sigOf(list: var): string {
        return JSON.stringify(list.map(sc => [sc.name, sc.enabled, sc.mirrorOf, sc.mode.w, sc.mode.h, Math.round(sc.mode.hz * 100), sc.scale, sc.transform, sc.x, sc.y]));
    }
    onStatusChanged: {
        const D = Strings.displays;
        // from `status` itself: the bindings over it may not have caught up yet in this handler
        const live = sortScreens(status.screens ?? []);
        const key = String(status.set?.key ?? "");
        const sig = sigOf(live);
        const names = live.map(sc => sc.name);
        const label = live.map(sc => sc.embedded ? sc.name : (sc.model || sc.name)).join(" + ");
        const t = status.trial ?? null;
        if (t)
            trialReadAt = Date.now();
        let text = "";
        if (lastKey !== "" && key !== "" && key !== lastKey) {
            const gone = lastNames.filter(n => !names.includes(n));
            const saved = live.some(sc => sc.saved) || !!status.main;
            if (gone.length > 0 && names.length < lastNames.length)
                text = saved ? D.disconnected.arg(gone[0]).arg(label) : D.disconnectedNew.arg(gone[0]);
            else
                text = saved ? D.connected.arg(label) : D.connectedNew;
            if (lastTrial && !t)
                text += D.trialEnded;
            if (dirty > 0)
                text += D.draftDropped;
            if (dirty > 0 || draft.main)
                discard();
            if (watching && text.trim() !== "")
                say("info", text.trim());
        } else if (lastSig !== "" && sig !== lastSig && dirty > 0 && !t && pendingOp === "" && Date.now() > quietUntil) {
            discard();                                // FR-052: changed from outside
            if (watching)
                say("info", D.draftDropped.trim());
        }
        // FR-026: the compositor side's own check 1 s after the try usually comes first, often before this
        // side has read the trial at all; it says which screen and which mode in lastRevert.refused. Each
        // revert is told once (the first read after the start only notes what was there).
        const lr = status.lastRevert ?? null;
        const lrKey = lr ? JSON.stringify([lr.at, lr.why, lr.refused?.screen ?? "", lr.refused?.asked ?? ""]) : "";
        let refusedSaid = false;
        if (lastRevertSeen !== null && lrKey !== lastRevertSeen && lr?.why === "refused" && lr.refused) {
            modeCheckPending = false;
            refusedSaid = true;
            say("error", refusedText(String(lr.refused.screen ?? ""), String(lr.refused.asked ?? "")));
        }
        if (status.available === true)
            lastRevertSeen = lrKey;
        if (lastTrial && !t && key === lastKey && pendingOp === "" && !refusedSaid) {
            const rem = Number(lastTrial.remaining_ms ?? 0) - (Date.now() - trialReadAt);
            say("info", rem <= 2500 ? D.timedOut : D.trialEnded.trim());
        }
        if (modeCheckPending)
            checkModes(live, t);
        lastKey = key;
        lastSig = sig;
        lastNames = names;
        lastTrial = t;
    }

    // --- Identify (FR-005; the big numbers are front B's) ------------------------------------------------
    property double identifyUntil: 0
    function identify(): string {
        identifyUntil = Date.now() + 2600;
        return "ok";
    }

    // FR-052: with the tab on screen, read again often enough to show a change within 1 s (some changes
    // raise no event).
    Timer {
        interval: 600
        repeat: true
        running: root.watching && root.supported
        onTriggered: Compositor.refreshDisplays()
    }

    // --- displays dump (contracts/ipc.md) -----------------------------------------------------------------
    function optionsAll(): var {
        const out = {};
        for (const sc of liveScreens)
            out[sc.id] = optionsOf(sc.id);
        return out;
    }
    function dump(page: var): var {
        const p = page ?? {};
        return {
            available: available,
            reason: reason,
            applyReason: applyReason,
            version: String(status.version ?? ""),
            set: screenSet,
            screens: screens,
            planned: planned,
            layout: layout,
            options: optionsAll(),
            main: mainId,
            mainLive: mainLive,
            draft: draft,
            dirty: dirty,
            messages: messages,
            trial: trial ? Object.assign({}, trial, { remaining_ms: Math.max(0, Number(trial.remaining_ms ?? 0) - (Date.now() - trialReadAt)), shownOn: p.dialogOn ?? [] }) : null,
            base: status.base ?? null,
            drift: drift,
            stateFile: String(status.stateFile ?? ""),
            applying: applying,
            pendingOp: pendingOp,
            focus: p.focus ?? null,
            dimmed: p.dimmed ?? {},
            geometry: p.geometry ?? null,
            lost: p.lost ?? []
        };
    }
    Connections {
        target: Compositor
        function onFixedDisplaysChanged(): void {
            root.discard();
            root.events = [];
        }
    }
}
