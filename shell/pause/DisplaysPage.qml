pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../ds"
import "../ds/base"
import "../ds/primitives"
import "../services"
import "../strings"
import "displays"
import "displays/arrange.js" as Arrange

// The pause menu's DISPLAYS (spec 018, FR-001 to FR-020, FR-040, FR-044, FR-065 to FR-069): page B of
// the approved prototype (1794017700-da09). On the left the list of screens (ScreenList); Enter swaps
// it for that screen's options (ScreenOptions), as SYSTEM does. On the right the map (ArrangeMap):
// cards on dotted paper, the key plate under it. The set of screens is in the header's corner.
// It draws the Displays service and asks it for every change, through its frozen interface only:
// what a row offers, the gluing (FR-015), the slots, S and the problems are arithmetic over the
// screens with the draft on top (displays/arrange.js), and their result goes back as Displays.set()
// calls; Apply, Keep, Revert, Undo, Forget and Identify are the service's. Nothing changes on the
// screens until Apply (FR-017).
// Keys (the prototype's): list ↑↓ select, Enter/→ options, Esc closes (with changes, asks Apply,
// Discard or Stay); options ↑↓ rows, ←→ change, Enter runs an action or turns a two-value row over, Esc
// back; anywhere outside the dialogs M move (arrows jump from slot to slot, Enter drops, Esc puts
// it back), R and Shift+R rotate, S swaps with the neighbour, I identifies, A applies, Z undoes.
// After Apply, "Keep this arrangement?" on every screen that is on, its count read from the
// compositor; a key already held when it opens (an Enter from the Apply row) doesn't count (FR-020).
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
    readonly property var window: QsWindow.window
    readonly property string menuScreen: window?.screen?.name ?? ""
    readonly property real dpr: Tokens.scaleOf(menuScreen)
    readonly property int motionMs: Tokens.motion.map

    // --- the screens with the draft on top --------------------------------------------------------------
    readonly property var screens: Displays.screens
    // Front C's service (T030) plans the draft itself, glued, and says what each row offers: then the
    // page draws `planned` and `optionsOf()` and sends one set() per change. Over the frozen skeleton
    // (no `planned`), the page does that arithmetic itself (displays/arrange.js). Either way the map
    // draws `eff`: each screen as it will be after Apply, the mirror's source as an id.
    readonly property bool serviceGlues: Displays.planned !== undefined && typeof Displays.optionsOf === "function"
    readonly property var eff: serviceGlues ? Arrange.effectiveAll(Displays.planned, null) : Arrange.effectiveAll(screens, Displays.draft)
    property int index: 0
    readonly property var current: eff[Math.min(index, eff.length - 1)] ?? null
    readonly property var problems: Arrange.problems(eff)

    // --- the page's state ----------------------------------------------------------------------------------
    property string mode: "list"             // "list" | "options" | "move" | "leave"
    property int row: 0                      // the options' cursor (rows, not the group's title)
    property var moveFrom: null              // M: where the screen was, for Esc
    property bool applying: false            // Apply asked, the compositor hasn't answered yet
    property string ending: ""               // "keep" | "revert": what we asked of the trial
    property int dsel: 0                     // the dialog's cursor
    property var note: null                  // { kind, text, at }: the map's message plate
    property double identUntil: 0
    property var heldAtOpen: ({})            // keys down when the trial's dialog opened (FR-020)
    property var down: ({})

    function say(kind: string, text: string): void {
        note = text === "" ? null : { kind: kind, text: text, at: Date.now() };
        noteTimer.interval = kind === "busy" ? 60000 : 9000;
        noteTimer.restart();
    }
    Timer {
        id: noteTimer
        onTriggered: root.note = null
    }
    // A new message of the service (kept, reverted, drift, a refused mode, a screen that came…) shows on
    // the plate too, when it first appears (front C's list is computed, so by its text). The service lists
    // what stays true (drift, a substitute mode, the state file) before its events, so a new one of those
    // must not lose to an older "Kept" (junção, US7.1): of the new ones, an error first, then a warning,
    // then the last.
    property var seenMessages: ({})
    Connections {
        target: Displays
        function onMessagesChanged(): void {
            const m = Displays.messages ?? [];
            const seen = {};
            const fresh = [];
            for (const x of m) {
                const key = `${x.kind}|${x.text}`;
                seen[key] = true;
                if (!root.seenMessages[key])
                    fresh.push(x);
            }
            const pick = fresh.find(x => x.kind === "error") ?? fresh.find(x => x.kind === "warn") ?? fresh[fresh.length - 1];
            if (pick)
                root.say(pick.kind === "error" ? "error" : pick.kind, String(pick.text ?? ""));
            root.seenMessages = seen;
        }
    }

    // --- the rows of a screen (FR-005 to FR-013) -------------------------------------------------------------
    // What the rows offer: the service's optionsOf() when it has one, else the page's own arithmetic.
    // { res: [{ w, h }], rates: [hz], scales: [n], mids: ["", id…], dim: { field: reason } }
    function offerOf(e: var): var {
        const D = Strings.displays;
        if (serviceGlues) {
            const o = Displays.optionsOf(e.id);
            if (o) {
                const res = (o.resolutions ?? []).map(t => { const m = /^(\d+)x(\d+)/.exec(t); return { w: Number(m[1]), h: Number(m[2]) }; });
                const rates = (o.rates ?? []).map(t => Number(String(t).split("@")[1]));
                return { res: res, rates: rates, scales: (o.scales ?? []).map(Number), mids: [""].concat(o.mirrors ?? []), dim: o.dimmed ?? {} };
            }
        }
        const live = e.enabled && !e.mirror, off = D.offOrMirroring, noList = e.modes.length === 0, dim = {};
        if (e.enabled && eff.filter(o => o.enabled && !o.mirror).length <= 1 && !e.mirror && !Arrange.mirroredBy(eff, e))
            dim.screen = D.lastOn;
        if (noList) {
            dim.resolution = D.noModes;
            dim.refresh = D.noModes;
        }
        if (!live)
            for (const f of ["resolution", "refresh", "scale", "orientation", "main"])
                dim[f] = dim[f] ?? off;
        if (Arrange.mirroredBy(eff, e))
            dim.mirror = D.mirroredCantMirror;
        else if (!e.enabled)
            dim.mirror = off;
        if (!Displays.available)
            dim.all = Displays.applyReason;
        let rates = Arrange.rates(e, e.mode.w, e.mode.h);
        if (!rates.some(r => Arrange.same(r, e.mode.hz)))
            rates = [e.mode.hz].concat(rates);
        let scales = Arrange.validScales(e.mode.w, e.mode.h);
        if (!scales.some(v => Math.abs(v - e.scale) < 1e-6)) {
            scales = scales.concat([e.scale]);
            scales.sort((a, b) => a - b);
        }
        return { res: Arrange.resolutions(e), rates: rates, scales: scales, mids: [""].concat(Arrange.mirrorSources(eff, e).map(o => o.id)), dim: dim };
    }
    function rowsFor(e: var): var {
        if (!e)
            return [];
        const D = Strings.displays, out = [];
        const o = offerOf(e), dim = o.dim;
        const row = (id, extra) => Object.assign({ id: id, label: D.rows[id === "screen" ? "screen" : id].label, type: "choice",
                                                    dimmed: dim[id] !== undefined, reason: dim[id] ?? "", desc: D.rows[id].desc }, extra);
        // Screen
        out.push(row("screen", { values: [D.stateOn, D.stateOff], index: e.enabled ? 0 : 1 }));
        // Resolution
        const res = o.res;
        const ri = Math.max(0, res.findIndex(r => r.w === e.mode.w && r.h === e.mode.h));
        const native = e.modes[0] ?? e.mode;
        out.push(row("resolution", { values: res.map(r => D.sizeValue.arg(r.w).arg(r.h)), index: ri, data: res,
                                     desc: D.rows.resolution.desc.arg(native.w).arg(native.h) }));
        // Refresh rate: the rates of this resolution (one in use outside the list, as it is)
        const rates = o.rates;
        out.push(row("refresh", { values: rates.map(r => D.hzValue.arg(Arrange.fmtHz(r))),
                                  index: Math.max(0, rates.findIndex(r => Arrange.same(r, e.mode.hz))), data: rates }));
        // Scale: whole pixels only (one in use outside the list, as it is: 1.40×)
        const scales = o.scales;
        const size0 = Arrange.logical(e.mode.w, e.mode.h, e.scale, 0);
        const has15 = scales.some(v => Math.abs(v - 1.5) < 1e-6);
        out.push(row("scale", { values: scales.map(v => D.scaleValue.arg(Arrange.fmtScale(v))),
                                index: Math.max(0, scales.findIndex(v => Math.abs(v - e.scale) < 1 / 240)), data: scales,
                                desc: D.rows.scale.desc.arg(e.mode.w).arg(e.mode.h).arg(D.scaleValue.arg(Arrange.fmtScale(e.scale))).arg(size0.lw).arg(size0.lh)
                                      + (has15 ? "" : D.scaleNotOffered.arg("1.50").arg(e.mode.w)) }));
        // Orientation: the rotation only; the transform's other bit (from the person's file) stays (data-model)
        out.push(row("orientation", { values: D.orientations, index: e.transform & 3 }));
        // Mirror: Off, or the same as a screen that is on and isn't a mirror (no chains, FR-013)
        const mids = o.mids;
        out.push(row("mirror", { values: mids.map(id => id === "" ? D.mirrorOff : D.mirrorOf.arg(Arrange.byId(eff, id)?.name ?? id)),
                                 index: Math.max(0, mids.indexOf(e.mirror)), data: mids }));
        // Main screen
        out.push(row("main", { values: [D.no, D.yes], index: Displays.mainId === e.id ? 1 : 0 }));
        // ALL SCREENS
        const all = dim.all;
        out.push({ group: D.allScreens });
        out.push({ id: "identify", label: D.allRows.identify.label, type: "action", desc: D.allRows.identify.desc });
        out.push({ id: "apply", label: D.allRows.apply.label, type: "action", dimmed: all !== undefined,
                   reason: all ?? "", desc: D.allRows.apply.desc.arg(Displays.trialMs / 1000) });
        out.push({ id: "undo", label: D.allRows.undo.label, type: "action", dimmed: Displays.dirty === 0,
                   reason: Displays.dirty === 0 ? D.nothingToUndo : "", desc: D.allRows.undo.desc });
        out.push({ id: "forget", label: D.allRows.forget.label, type: "action", dimmed: all !== undefined,
                   reason: all ?? "", desc: D.allRows.forget.desc.arg(Displays.trialMs / 1000) });
        return out;
    }
    // By value: a move changes `current` (its x, y) but not its rows, and a new array would rebuild every
    // row of the options card (hidden or not) in the frame the card starts to slide.
    readonly property string entriesKey: JSON.stringify(rowsFor(current))
    readonly property var entries: JSON.parse(entriesKey)
    readonly property var rows: entries.filter(r => r.group === undefined)
    readonly property var currentRow: rows[Math.min(row, rows.length - 1)] ?? null

    // --- changes: worked on a copy, then sent as set() calls -----------------------------------------------
    // Every field of every screen that differs between `work` and the screens as they are now.
    function commit(work: var): void {
        for (const w of work) {
            const e = Arrange.byId(eff, w.id);
            if (!e)
                continue;
            if (w.enabled !== e.enabled)
                Displays.set(w.id, "enabled", w.enabled);
            if (w.mode.w !== e.mode.w || w.mode.h !== e.mode.h || !Arrange.same(w.mode.hz, e.mode.hz))
                Displays.set(w.id, "mode", `${w.mode.w}x${w.mode.h}@${w.mode.hz}`);
            if (Math.abs(w.scale - e.scale) > 1e-9)
                Displays.set(w.id, "scale", w.scale);
            if (w.transform !== e.transform)
                Displays.set(w.id, "transform", w.transform);
            if (w.mirror !== e.mirror)
                Displays.set(w.id, "mirror", w.mirror);
            if (Arrange.inLayout(w) && w.x !== e.x)
                Displays.set(w.id, "x", w.x);
            if (Arrange.inLayout(w) && w.y !== e.y)
                Displays.set(w.id, "y", w.y);
        }
    }
    // The main screen leaves one that goes off or mirrors (FR-053): to the first one on.
    function passMain(work: var, fromId: string): void {
        if (Displays.mainId !== fromId)
            return;
        const next = work.find(o => o.id !== fromId && Arrange.inLayout(o));
        if (next)
            Displays.set(next.id, "main", true);
    }
    function changeRow(r: var, k: int): void {
        const e = current;
        if (!e || !r || r.type !== "choice")
            return;
        if (r.dimmed) {
            say("warn", r.reason);
            return;
        }
        if (k < 0 || k >= r.values.length || k === r.index)
            return;
        Sounds.play("change");
        const D = Strings.displays;
        if (serviceGlues) {
            serviceChange(e, r, k);
            return;
        }
        const work = Arrange.clone(eff), i = Arrange.indexOfId(work, e.id), w = work[i];
        const old = Arrange.rect(w);
        switch (r.id) {
        case "screen":
            if (k === 1) {
                w.enabled = false;
                work.forEach((o, j) => {
                    if (o.mirror === w.id) {
                        o.mirror = "";
                        Arrange.placeRight(work, j);
                    }
                });
                passMain(work, w.id);
            } else {
                w.enabled = true;
                Arrange.placeRight(work, i);
            }
            Arrange.normalize(work);
            break;
        case "resolution": {
            const res = r.data[k], rates = Arrange.rates(w, res.w, res.h);
            w.mode = { w: res.w, h: res.h, hz: rates.some(x => Arrange.same(x, w.mode.hz)) ? w.mode.hz : (rates.length ? Math.max(...rates) : w.mode.hz) };
            const valid = Arrange.validScales(res.w, res.h);
            if (!valid.some(v => Math.abs(v - w.scale) < 1e-6) && valid.length) {
                const ns = valid.reduce((a, b) => Math.abs(b - w.scale) < Math.abs(a - w.scale) ? b : a, valid[0]);
                say("info", D.scaleMoved.arg(D.scaleValue.arg(Arrange.fmtScale(ns))).arg(D.scaleValue.arg(Arrange.fmtScale(w.scale))).arg(res.w).arg(res.h));
                w.scale = ns;
            }
            Arrange.resized(w);
            Arrange.glue(work, i, old);
            break;
        }
        case "refresh":
            w.mode = { w: w.mode.w, h: w.mode.h, hz: r.data[k] };
            break;
        case "scale":
            w.scale = r.data[k];
            Arrange.resized(w);
            Arrange.glue(work, i, old);
            break;
        case "orientation":
            w.transform = (w.transform & 4) | k;
            Arrange.resized(w);
            Arrange.glue(work, i, old);
            break;
        case "mirror":
            w.mirror = r.data[k];
            if (w.mirror === "")
                Arrange.placeRight(work, i);
            else
                passMain(work, w.id);
            Arrange.normalize(work);
            break;
        case "main":
            if (k === 1)
                Displays.set(w.id, "main", true);
            else
                passMain(work, w.id);
            return;
        }
        commit(work);
    }
    // Front C's service: one set() per change; it glues, keeps the rate, moves the scale and says so.
    function serviceChange(e: var, r: var, k: int): void {
        let res = "ok";
        switch (r.id) {
        case "screen":
            res = Displays.set(e.id, "enabled", k === 0);
            break;
        case "resolution":
            res = Displays.set(e.id, "mode", `${r.data[k].w}x${r.data[k].h}`);
            break;
        case "refresh":
            res = Displays.set(e.id, "mode", `${e.mode.w}x${e.mode.h}@${r.data[k]}`);
            break;
        case "scale":
            res = Displays.set(e.id, "scale", r.data[k]);
            break;
        case "orientation":
            res = Displays.set(e.id, "transform", k);
            break;
        case "mirror":
            res = Displays.set(e.id, "mirror", r.data[k]);
            break;
        case "main": {
            const next = k === 1 ? e : eff.find(o => o.id !== e.id && Arrange.inLayout(o));
            if (next)
                res = Displays.set(next.id, "main", true);
            break;
        }
        }
        if (String(res).startsWith("error"))
            say("warn", String(res).replace(/^error: ?/, ""));
    }
    function runAction(id: string): void {
        const D = Strings.displays;
        if (id === "identify")
            identify();
        else if (id === "apply")
            apply();
        else if (id === "undo")
            undo();
        else if (id === "forget") {
            if (!screens.some(sc => sc.saved && Object.keys(sc.saved).length > 0)) {
                say("info", D.nothingSaved);
                return;
            }
            const r = Displays.forgetSet();
            if (r.startsWith("error"))
                say("error", r.replace(/^error: /, ""));
        }
    }

    // --- the map's keys -------------------------------------------------------------------------------------
    function identify(): void {
        Sounds.play("confirm");
        Displays.identify();
        identUntil = Date.now() + 2600;
        identTimer.restart();
    }
    Timer {
        id: identTimer
        interval: 2600
        onTriggered: root.identUntil = 0
    }
    readonly property bool identifying: identUntil > 0
    function apply(): void {
        const D = Strings.displays;
        if (problems.overlap) {
            say("error", D.overlap);
            return;
        }
        if (Displays.dirty === 0) {
            say("info", D.nothingToApply);
            return;
        }
        const r = Displays.apply();
        if (r.startsWith("error")) {
            say("error", r.replace(/^error: /, ""));
            return;
        }
        Sounds.play("confirm");
        if (mode === "move" || mode === "leave")
            mode = "list";
        applying = true;
        say("busy", D.applying);
    }
    function undo(): void {
        const D = Strings.displays;
        if (Displays.dirty === 0) {
            say("info", D.nothingToUndo);
            return;
        }
        Sounds.play("back");
        Displays.discard();
        say("info", D.undone);
    }
    function rotate(dir: int): void {
        const e = current;
        if (!e)
            return;
        if (!Arrange.inLayout(e)) {
            say("warn", Strings.displays.rotateNeedsOn);
            return;
        }
        if (serviceGlues) {
            Sounds.play("change");
            const res = Displays.set(e.id, "transform", ((e.transform & 3) + dir + 4) % 4);
            if (res.startsWith("error"))
                say("warn", res.replace(/^error: ?/, ""));
            return;
        }
        const work = Arrange.clone(eff), i = Arrange.indexOfId(work, e.id), w = work[i], old = Arrange.rect(w);
        w.transform = (w.transform & 4) | (((w.transform & 3) + dir + 4) % 4);
        Arrange.resized(w);
        Arrange.glue(work, i, old);
        Sounds.play("change");
        commit(work);
    }
    function swap(): void {
        const e = current;
        if (!e || !Arrange.inLayout(e))
            return;
        const work = Arrange.clone(eff), r = Arrange.swap(work, Arrange.indexOfId(work, e.id));
        if (!r) {
            say("info", Strings.displays.noSwap);
            return;
        }
        Sounds.play("change");
        commit(work);
        say("info", Strings.displays.swapped.arg(Arrange.byId(work, r.a).name).arg(Arrange.byId(work, r.b).name));
    }
    function startMove(): void {
        const e = current, D = Strings.displays;
        if (!e)
            return;
        if (!Arrange.inLayout(e)) {
            say("warn", D.onlyOnHavePlace);
            return;
        }
        if (eff.filter(Arrange.inLayout).length < 2) {
            say("info", D.oneScreenNoMove);
            return;
        }
        Sounds.play("confirm");
        moveFrom = { mode: mode, positions: eff.filter(Arrange.inLayout).map(o => ({ id: o.id, x: o.x, y: o.y })) };
        mode = "move";
    }
    function moveToward(dx: int, dy: int): void {
        const work = Arrange.clone(eff), i = Arrange.indexOfId(work, current.id);
        const slot = Arrange.slotToward(work, i, dx, dy);
        if (!slot) {
            say("info", Strings.displays.noPlace);
            return;
        }
        work[i].x = slot.x;
        work[i].y = slot.y;
        Arrange.normalize(work);
        Sounds.play("move");
        commit(work);
    }
    function endMove(keep: bool): void {
        const from = moveFrom;
        moveFrom = null;
        mode = from?.mode === "options" ? "options" : "list";
        if (keep) {
            Sounds.play("confirm");
            say("info", Strings.displays.placed.arg(current?.name ?? ""));
            return;
        }
        Sounds.play("back");
        const work = Arrange.clone(eff);
        for (const p of from?.positions ?? []) {
            const w = Arrange.byId(work, p.id);
            if (w) {
                w.x = p.x;
                w.y = p.y;
            }
        }
        commit(work);
    }
    // A card dropped in a slot (the drag, FR-067).
    function drop(id: string, x: int, y: int): void {
        const work = Arrange.clone(eff), w = Arrange.byId(work, id);
        if (!w)
            return;
        w.x = x;
        w.y = y;
        Arrange.normalize(work);
        commit(work);
        say("info", Strings.displays.placed.arg(w.name));
    }
    function selectId(id: string): void {
        const i = Arrange.indexOfId(eff, id);
        if (i >= 0 && i !== index) {
            Sounds.play("move");
            index = i;
        }
    }

    // --- the trial (FR-018 to FR-022) ---------------------------------------------------------------------
    readonly property var trial: Displays.trial
    readonly property bool trialShown: trial !== null && trial !== undefined
    readonly property int trialMs: Number(trial?.ms ?? Displays.trialMs) || 15000
    property double deadline: 0
    property double now: Date.now()
    onTrialChanged: {
        const t = Displays.trial;           // (trialShown may not be re-read yet here)
        if (t === null || t === undefined) {
            if (deadline > 0)
                trialEnded();
            deadline = 0;
            return;
        }
        // Never show more time than the compositor has (FR-020).
        const readAt = Number(Displays.trialReadAt ?? 0) > 0 ? Number(Displays.trialReadAt) : Date.now();
        const cand = readAt + Math.max(0, Number(t.remaining_ms ?? trialMs));
        if (deadline <= 0) {
            deadline = cand;
            trialOpened();
        } else {
            deadline = Math.min(deadline, cand);
        }
        now = Date.now();
    }
    function trialOpened(): void {
        applying = false;
        ending = "";
        dsel = 0;
        heldAtOpen = Object.assign({}, down);
        if (mode === "move" || mode === "leave")
            mode = "list";
        say("", "");
        Sounds.play("dialog");
    }
    function trialEnded(): void {
        const D = Strings.displays;
        const how = ending;
        ending = "";
        if (serviceGlues)
            return;                         // front C's service says it (kept, reverted, no answer)
        if (how === "keep") {
            const cfg = screens.filter(sc => sc.fileRule).map(sc => sc.name);
            say("ok", cfg.length ? D.keptConfig.arg(Displays.screenSet.label).arg(cfg.join(" and ")) : D.kept.arg(Displays.screenSet.label));
        } else if (how === "revert")
            say("info", D.reverted);
        else
            say("info", D.timedOut);
    }
    Timer {
        interval: Tokens.reduced ? 250 : 50
        repeat: true
        running: root.trialShown
        onTriggered: root.now = Date.now()
    }
    readonly property int secondsLeft: trialShown ? Math.max(0, Math.ceil((deadline - now) / 1000)) : 0
    // Reduce motion: the bar moves once a second (FR-068).
    readonly property real fraction: !trialShown ? -1 : Tokens.instant ? secondsLeft * 1000 / trialMs : Math.max(0, deadline - now) / trialMs
    function keepOrRevert(i: int): void {
        if (i === 0) {
            ending = "keep";
            Sounds.play("confirm");
            const r = Displays.keep();
            if (r.startsWith("error"))
                say("error", Strings.displays.keepTooLate);
        } else {
            ending = "revert";
            Sounds.play("back");
            Displays.revert();
        }
    }
    Connections {
        target: Compositor
        function onDisplaysDone(op: string, ok: bool, text: string): void {
            // FR-019: the ring stays until the dialog opens (trialOpened), or the try fails.
            if (op === "try" && !ok) {
                root.applying = false;
                root.say("error", text.replace(/^error: /, ""));
            } else if (op === "try")
                applyingGuard.restart();
        }
    }
    // A try that answered ok but brought no trial (the compositor ended it at once): the ring goes anyway.
    Timer {
        id: applyingGuard
        interval: 3000
        onTriggered: root.applying = false
    }
    // Esc with changes (FR-017).
    function leaveChoose(i: int): void {
        mode = "list";
        if (i === 0)
            apply();
        else if (i === 1) {
            Sounds.play("back");
            Displays.discard();
            closeRequested();
        } else
            Sounds.play("back");
    }
    function tryClose(): void {
        if (Displays.dirty > 0) {
            Sounds.play("dialog");
            dsel = 0;
            mode = "leave";
        } else
            closeRequested();
    }

    // --- the footer --------------------------------------------------------------------------------------
    readonly property bool dialogOpen: trialShown || mode === "leave"
    readonly property bool footerBlank: dialogOpen
    readonly property string footerLeft: {
        const sc = current, D = Strings.displays;
        if (!sc || applying || dialogOpen)
            return "";
        if (mode === "move")
            return D.footerMoving;
        if (mode === "options")
            return "";                      // the row's description is at the options card's foot
        const desc = sc.embedded ? D.builtInScreen : (sc.description || sc.name);
        if (!sc.enabled)
            return D.footerOff.arg(sc.name);
        if (sc.mirror) {
            const src = Arrange.byId(eff, sc.mirror);
            return D.footerMirror.arg(sc.name).arg(desc).arg(src ? src.name : sc.mirror);
        }
        return D.footerOn.arg(sc.name).arg(desc).arg(sc.lw).arg(sc.lh);
    }
    readonly property var keys: {
        const K = Strings.settings, D = Strings.displays;
        if (dialogOpen)
            return [];
        if (mode === "move")
            return [{ key: D.keyArrows, label: D.place }, { key: K.keyEnter, label: D.drop }, { key: K.keyEsc, label: D.cancel }];
        if (mode === "options")
            return [{ key: K.keyUpDown, label: K.select }, { key: K.keyLeftRight, label: K.change }, { key: K.keyEnter, label: D.choose },
                    { key: K.keyEsc, label: K.back }];
        return [{ key: K.keyUpDown, label: K.select }, { key: K.keyEnter, label: D.options }, { key: K.keyEsc, label: K.close }];
    }
    readonly property var dialogKeys: {
        const K = Strings.settings, D = Strings.displays;
        return [{ key: K.keyUpDown, label: K.select }, { key: K.keyEnter, label: D.choose },
                { key: K.keyEsc, label: trialShown ? D.revert : D.stay }];
    }
    readonly property var dialog: {
        const D = Strings.displays;
        if (trialShown)
            return { title: D.keepTitle, text: D.keepBody.arg(`<b>${secondsLeft}</b>`), rows: [D.keep, D.revert], fraction: fraction };
        if (mode === "leave") {
            const n = Displays.dirty;
            return { title: D.leaveTitle, text: (n === 1 ? D.leaveOne : D.leaveMany).arg(n), rows: [D.apply, D.discard, D.stay], fraction: -1 };
        }
        return { title: "", text: "", rows: [], fraction: -1 };
    }

    // --- the menu's calls ------------------------------------------------------------------------------
    function restart(): void {
        index = 0;
        row = 0;
        mode = "list";
        moveFrom = null;
        note = null;
        identUntil = 0;
    }
    function enter(): void {
        Displays.watching = true;
    }
    function leave(): void {
        if (mode === "move")
            endMove(false);
        if (mode === "leave")
            mode = "list";
        Displays.watching = false;
    }
    onActiveChanged: Displays.watching = active
    // A screen that comes or goes: the cursor stays on one that exists (FR-051).
    onEffChanged: if (index >= eff.length) index = Math.max(0, eff.length - 1)

    // --- keys ----------------------------------------------------------------------------------------------
    function isEnter(k: int): bool {
        return k === Qt.Key_Return || k === Qt.Key_Enter;
    }
    function mapKey(event: var): bool {
        const k = event.key;
        if (k === Qt.Key_M)
            startMove();
        else if (k === Qt.Key_R)
            rotate(event.modifiers & Qt.ShiftModifier ? -1 : 1);
        else if (k === Qt.Key_S)
            swap();
        else if (k === Qt.Key_I)
            identify();
        else if (k === Qt.Key_A)
            apply();
        else if (k === Qt.Key_Z)
            undo();
        else
            return false;
        return true;
    }
    function dialogKey(event: var, n: int, choose: var, esc: int): void {
        const k = event.key;
        if (k === Qt.Key_Up || k === Qt.Key_Down) {
            Sounds.play("move");
            dsel = (dsel + (k === Qt.Key_Down ? 1 : -1) + n) % n;
        } else if (isEnter(k) || k === Qt.Key_Space)
            choose(dsel);
        else if (k === Qt.Key_Escape)
            choose(esc);
    }
    function onKey(event: var): void {
        const k = event.key;
        event.accepted = true;
        if (identifying && k !== Qt.Key_Tab && k !== Qt.Key_Backtab) {
            identUntil = 0;
            identCut = Number(Displays.identifyUntil ?? 0);
            if (k === Qt.Key_I || k === Qt.Key_Escape)
                return;
        }
        if (trialShown) {
            // FR-020: a key held since before the dialog (its repeats too) is not an answer.
            if (event.isAutoRepeat || heldAtOpen[k])
                return;
            dialogKey(event, 2, i => root.keepOrRevert(i), 1);
            return;
        }
        if (mode === "leave") {
            if (event.isAutoRepeat && isEnter(k))
                return;
            dialogKey(event, 3, i => root.leaveChoose(i), 2);
            return;
        }
        if (applying) {
            if (k === Qt.Key_Tab || k === Qt.Key_Backtab)
                event.accepted = false;
            return;
        }
        if (mode === "move") {
            if (k === Qt.Key_Left)
                moveToward(-1, 0);
            else if (k === Qt.Key_Right)
                moveToward(1, 0);
            else if (k === Qt.Key_Up)
                moveToward(0, -1);
            else if (k === Qt.Key_Down)
                moveToward(0, 1);
            else if (isEnter(k) || k === Qt.Key_Space || k === Qt.Key_M)
                endMove(true);
            else if (k === Qt.Key_Escape)
                endMove(false);
            else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) {
                endMove(false);
                event.accepted = false;
            }
            return;
        }
        if (mode === "options") {
            const r = currentRow, n = rows.length;
            if (k === Qt.Key_Up || k === Qt.Key_Down) {
                const next = Math.max(0, Math.min(n - 1, row + (k === Qt.Key_Down ? 1 : -1)));
                if (next !== row)
                    Sounds.play("move");
                row = next;
            } else if (k === Qt.Key_Left || k === Qt.Key_Right) {
                if (r && r.type === "choice")
                    changeRow(r, r.index + (k === Qt.Key_Right ? 1 : -1));
                else if (k === Qt.Key_Left)
                    back();
            } else if (isEnter(k) || k === Qt.Key_Space) {
                if (event.isAutoRepeat)
                    return;
                if (r && r.type === "action") {
                    if (r.dimmed)
                        say("info", r.reason);
                    else
                        runAction(r.id);
                } else if (r && r.values.length === 2)
                    changeRow(r, 1 - r.index);
            } else if (k === Qt.Key_Escape)
                back();
            else if (!mapKey(event))
                event.accepted = false;
            return;
        }
        // the list
        const n = eff.length;
        if ((k === Qt.Key_Up || k === Qt.Key_Down) && n > 0) {
            const next = Math.max(0, Math.min(n - 1, index + (k === Qt.Key_Down ? 1 : -1)));
            if (next !== index)
                Sounds.play("move");
            index = next;
        } else if (isEnter(k) || k === Qt.Key_Right || k === Qt.Key_Space) {
            if (!event.isAutoRepeat)
                openOptions();
        } else if (k === Qt.Key_Escape)
            tryClose();
        else if (!mapKey(event))
            event.accepted = false;
    }
    function openOptions(): void {
        if (!current)
            return;
        Sounds.play("confirm");
        row = 0;
        mode = "options";
    }
    function back(): void {
        Sounds.play("back");
        mode = "list";
    }

    Item {
        id: keysItem
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (!event.isAutoRepeat)
                root.down = Object.assign({}, root.down, { [event.key]: true });
            root.onKey(event);
        }
        Keys.onReleased: event => {
            if (event.isAutoRepeat)
                return;
            const d = Object.assign({}, root.down);
            delete d[event.key];
            root.down = d;
            if (root.heldAtOpen[event.key]) {
                const h = Object.assign({}, root.heldAtOpen);
                delete h[event.key];
                root.heldAtOpen = h;
            }
        }
    }

    // --- layout --------------------------------------------------------------------------------------------
    readonly property int topY: u(startY)
    readonly property int bottomY: height - u(Tokens.space.popupH - 820) - u(24)

    // The set of screens, over the map's right corner: "PROFILE eDP-1 + DELL P2425HE" (the title's row
    // has the menu's clock on its right, so the set sits at the body's top, as front 0 placed it).
    Row {
        id: header
        anchors.right: map.right
        y: root.topY
        spacing: u(10)
        Label {
            s: root.s
            role: "small"
            color: Tokens.color.mediumGray
            text: Strings.displays.profile
        }
        Label {
            s: root.s
            role: "small"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            text: Displays.screenSet.label
            elide: Text.ElideLeft
            width: Math.min(implicitWidth, map.width - u(120))
        }
    }

    ScreenList {
        id: list
        x: root.hx(48)
        y: root.topY
        width: fitWidth
        maxWidth: root.u(600)                // the options' width, which takes the list's place
        height: Math.min(implicitHeight, root.bottomY - y)
        visible: root.mode !== "options" && !(root.mode === "move" && root.moveFrom?.mode === "options")
        s: root.s
        screens: root.eff
        currentIndex: root.index
        focused: root.mode === "list" && !root.dialogOpen
        onActivated: i => {
            if (root.dialogOpen || root.applying)
                return;
            if (i === root.index && root.mode === "list")
                root.openOptions();
            else
                root.index = i;
        }
        onCursorRequested: i => root.index = i
    }

    ScreenOptions {
        id: options
        x: root.hx(48)
        y: root.topY
        width: root.u(600)
        height: root.bottomY - y
        visible: !list.visible
        s: root.s
        dpr: root.dpr
        title: root.current ? Strings.displays.optionsTitle.arg(root.current.number).arg(root.current.name) : ""
        subtitle: root.current?.label ?? ""
        note: {
            const e = root.current;
            if (!e)
                return "";
            if (e.fileRule)
                return Strings.displays.configNote;
            const twin = root.eff.find(o => o.id !== e.id && o.description !== "" && o.description === e.description);
            return twin ? Strings.displays.twins.arg(e.name).arg(twin.name) : "";
        }
        entries: root.entries
        description: root.currentRow ? (root.currentRow.dimmed && root.currentRow.reason ? root.currentRow.reason : root.currentRow.desc) : ""
        descriptionAlert: root.currentRow?.dimmed === true && (root.currentRow?.reason ?? "") !== ""
        currentIndex: root.row
        focused: root.mode === "options" && !root.dialogOpen
        onHoveredIndex: i => {
            if (root.mode === "options" && !root.dialogOpen && root.pointerMoved)
                root.row = i;
        }
        onStepped: (i, dir) => {
            root.row = i;
            const r = root.rows[i];
            if (r)
                root.changeRow(r, r.index + dir);
        }
        onActivated: i => {
            if (root.dialogOpen || root.applying)
                return;
            root.row = i;
            const r = root.rows[i];
            if (!r)
                return;
            if (r.type === "action") {
                if (r.dimmed)
                    root.say("info", r.reason);
                else
                    root.runAction(r.id);
            } else if (r.values.length === 2)
                root.changeRow(r, 1 - r.index);
        }
        onCursorRequested: i => root.row = i
    }

    // The map: right of the list (layout B), or of the options card when they're open.
    ArrangeMap {
        id: map
        x: options.visible ? root.hx(48) + options.width + root.u(40) : root.hx(48) + list.width + root.u(44)
        y: root.topY + root.u(40)
        width: (root.stretch ? root.width - root.hx(48) : root.u(Tokens.space.popupW - 48)) - x
        height: root.bottomY - y
        s: root.s
        dpr: root.dpr
        screens: root.eff
        selectedId: root.current?.id ?? ""
        mainId: Displays.mainId
        focusMode: root.mode === "move" ? "move" : root.mode === "options" ? "options" : "list"
        motionMs: root.motionMs
        dirty: Displays.dirty
        movingLabel: Strings.displays.moving.arg(root.current?.name ?? "")
        interactive: !root.dialogOpen && !root.applying
        message: root.plateMessage
        onSelectRequested: id => {
            if (root.mode === "move")
                root.endMove(false);
            root.selectId(id);
        }
        onDropRequested: (id, x, y) => root.drop(id, x, y)
        onOptionsRequested: id => {
            root.selectId(id);
            root.openOptions();
        }
        onKeyRequested: key => {
            const D = Strings.displays;
            if (root.dialogOpen || root.applying)
                return;
            if (key === D.keyMove) root.startMove();
            else if (key === D.keyRotate) root.rotate(1);
            else if (key === D.keySwap) root.swap();
            else if (key === D.keyIdentify) root.identify();
            else if (key === D.keyApply) root.apply();
            else if (key === D.keyUndo) root.undo();
            else if (key === Strings.settings.keyEnter) root.endMove(true);
            else if (key === Strings.settings.keyEsc) root.endMove(false);
        }
    }
    // Two screens that look the same (FR-044): told apart by the port, and the plate says so.
    // What the map's plate shows: the newest message for a few seconds, else a drift that still holds (fix of
    // 15.11: a drift found with the tab closed was "seen" and never shown, and the plate said APPLIED), else the twins.
    readonly property var driftNote: {
        const d = Displays.drift ?? [];
        if (d.length === 0)
            return null;
        const more = d.length > 1 ? ` (+${d.length - 1})` : "";
        return { kind: "warn", text: Displays.driftText(d[0]) + more };
    }
    readonly property var plateMessage: root.note ?? root.driftNote ?? (root.twinsNote !== "" ? { kind: "info", text: root.twinsNote } : null)
    readonly property string twinsNote: {
        for (const e of eff)
            for (const o of eff)
                if (o.id !== e.id && e.description !== "" && o.description === e.description)
                    return Strings.displays.twins.arg(e.name).arg(o.name);
        return "";
    }

    // FR-019: the ring and "Applying…" on the footer's left while Apply waits for the compositor.
    Row {
        id: applyingRow
        visible: root.applying
        x: root.u(48)
        y: root.height - root.u(Tokens.space.popupH - 846) + Math.round((root.u(30) - height) / 2)
        spacing: root.u(10)
        LoadingRing {
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            size: 26
            running: root.applying
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            role: "small"
            text: Strings.displays.applyingArrangement
            color: Tokens.color.mediumGray
        }
    }

    // Identify on the menu's own screen; OtherScreens takes the rest.
    readonly property var menuWho: {
        const all = Quickshell.screens.map(sc => sc.name);
        let sc = screens.find(x => x.name === menuScreen);
        if (!sc)
            sc = screens[Math.max(0, all.indexOf(menuScreen))] ?? null;
        return sc ? { number: sc.number, port: sc.name } : { number: 0, port: menuScreen };
    }
    Identify {
        id: ident
        anchors.centerIn: parent
        z: 9
        s: root.s
        number: root.menuWho.number
        port: root.menuWho.port
        shown: (root.identifying || (root.svcIdentify > root.identNow && root.svcIdentify > root.identCut)) && !root.trialShown
    }
    readonly property double svcIdentify: Number(Displays.identifyUntil ?? 0)
    property double identNow: 0
    property double identCut: 0                  // a key hid the service's Identify (`displays identify`)
    Timer {
        // the service's Identify (`displays identify` over IPC) ends by itself too
        interval: 200
        repeat: true
        running: root.svcIdentify > root.identCut
        onTriggered: {
            root.identNow = Date.now();
            if (root.svcIdentify <= root.identNow)
                root.identCut = root.svcIdentify;      // over: stop ticking
        }
        onRunningChanged: if (running) root.identNow = Date.now()
    }

    KeepDialog {
        id: dialogItem
        anchors.fill: parent
        z: 10
        s: root.s
        dpr: root.dpr
        shown: root.dialogOpen
        title: root.dialog.title
        text: root.dialog.text
        rows: root.dialog.rows
        current: root.dsel
        fraction: root.dialog.fraction
        keys: root.dialogKeys
        onChosen: i => {
            root.dsel = i;
            if (root.trialShown)
                root.keepOrRevert(i);
            else
                root.leaveChoose(i);
        }
    }

    OtherScreens {
        id: others
        menuScreen: root.menuScreen
        screens: root.screens
        identifying: ident.shown
        trialShown: root.trialShown
        dialogTitle: root.dialog.title
        dialogText: root.dialog.text
        dialogRows: root.dialog.rows
        dialogCurrent: root.dsel
        dialogFraction: root.dialog.fraction
        onChosen: i => root.keepOrRevert(i)
    }

    // --- the pointer: hover moves the options' cursor only when the pointer really moved ---------------------
    property bool pointerMoved: false
    HoverHandler {
        id: pointer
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

    // --- dump (contracts/ipc.md) ---------------------------------------------------------------------------
    function rectOf(item: Item): var {
        if (!item || !item.visible)
            return null;
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }
    function geometry(): var {
        const item = mode === "options" ? options.rowAt(row) : list.itemAt(index);
        return { item: rectOf(item), value: null, columns: { left: rectOf(list.visible ? list : options), right: rectOf(map) } };
    }
    // Every dimmed row of every screen and why (FR-006, FR-010, FR-013, FR-027).
    function dimmedAll(): var {
        const out = {};
        for (const e of eff)
            for (const r of rowsFor(e)) {
                if (r.group !== undefined || !r.dimmed)
                    continue;
                const key = r.id === "identify" || r.id === "apply" || r.id === "undo" || r.id === "forget" ? `all.${r.id}` : `${e.id}.${r.id}`;
                out[key] = r.reason;
            }
        if (!Displays.available)
            out["all.apply"] = Displays.applyReason;
        return out;
    }
    // Every row's value of every screen, as shown (SC-001).
    function valuesAll(): var {
        const out = {};
        for (const e of eff)
            for (const r of rowsFor(e))
                if (r.group === undefined && r.type === "choice")
                    out[`${e.id}.${r.id}`] = { value: r.values[r.index] ?? "", values: r.values };
        return out;
    }
    function pageState(): var {
        const r = currentRow;
        const inAll = mode === "options" && r && ["identify", "apply", "undo", "forget"].includes(r.id);
        return {
            focus: { list: mode === "options" ? (inAll ? "all" : "options") : "screens", screen: current?.id ?? "", option: mode === "options" ? (r?.id ?? "") : "" },
            dimmed: dimmedAll(),
            geometry: {
                s: Math.round(s * 1000) / 1000,
                header: rectOf(header),
                list: rectOf(list),
                options: rectOf(options),
                optionsWindow: options.visible ? rectOf(options.windowItem) : null,
                map: rectOf(map.paneItem),
                cards: map.cardsGeometry(),
                ghost: map.ghostGeometry(),
                plate: map.plateGeometry(),
                message: map.messageGeometry(),
                footer: { y: Math.round(mapToItem(null, 0, height - u(Tokens.space.popupH - 820)).y), applying: rectOf(applyingRow) },
                dialog: dialogOpen ? dialogItem.geometry() : null,
                identify: rectOf(ident)
            },
            dialogOn: trialShown ? [menuScreen].concat(others.dialogOn) : [],
            lost: map.cardsGeometry().filter(c => c.lost.length > 0 || c.overflow.length > 0).map(c => ({ id: c.id, lost: c.lost, overflow: c.overflow }))
        };
    }
    function dumpState(): var {
        const d = Displays.dump(pageState());
        // The page's own part: what the tab shows (front B), besides the service's.
        d.page = {
            mode: mode,
            row: currentRow?.id ?? "",
            rows: entries.filter(x => x.group === undefined).map(x => ({ id: x.id, label: x.label, value: x.type === "choice" ? (x.values[x.index] ?? "") : "",
                                                                         values: x.values ?? [], dimmed: x.dimmed === true, reason: x.reason ?? "", desc: x.desc })),
            group: entries.filter(x => x.group !== undefined).map(x => x.group),
            values: valuesAll(),
            effective: eff.map(e => ({ id: e.id, name: e.name, number: e.number, enabled: e.enabled, mirror: e.mirror, mode: e.mode, scale: e.scale,
                                       transform: e.transform, x: e.x, y: e.y, lw: e.lw, lh: e.lh })),
            problems: { overlap: problems.overlap, bad: Object.keys(problems.bad), alone: problems.alone },
            note: note ? { kind: note.kind, text: note.text } : null,
            shown: plateMessage ? { kind: plateMessage.kind, text: plateMessage.text } : null,
            twins: twinsNote,
            optionsNote: options.note,
            applying: applying,
            dialog: dialogOpen ? { title: dialog.title, text: dialog.text, rows: dialog.rows, current: dsel, seconds: trialShown ? secondsLeft : null,
                                    fraction: dialog.fraction, held: Object.keys(heldAtOpen) } : null,
            identify: ident.shown,
            footerLeft: footerLeft,
            keys: keys.map(k => `${k.key} ${k.label}`),
            plate: map.plateKeys.map(k => `${k.key} ${k.label}`).concat([map.pend.text]),
            motionMs: motionMs,
            optionsScroll: options.visible ? options.scrollState() : null,
            description: options.visible ? options.descriptionState() : null
        };
        return d;
    }
}
