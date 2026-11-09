pragma Singleton

import QtQuick
import Quickshell
import "../strings"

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
// Front 0 is a skeleton over the fixtures and the adapter: no collage (FR-015), no checks of modes and
// scales (FR-006 to FR-010), no drift; those are front C's.
Singleton {
    id: root

    readonly property var status: Compositor.displays
    readonly property bool supported: Compositor.supports("monitorSet")
    readonly property bool available: supported && status.available === true
    readonly property string reason: available ? "" : (Strings.displays.reasons[supported ? (status.reason || "missing") : "none"] ?? Strings.displays.reasons.missing)
    readonly property string applyReason: available ? "" : reason
    property bool watching: false
    onWatchingChanged: {
        Compositor.displaysWatching = watching;
        if (watching)
            Compositor.refreshDisplays();
    }

    // --- the screens, numbered (FR-004) ---------------------------------------------------------------
    function rotationMark(transform: int): string {
        const r = (Number(transform) || 0) & 3;
        return r === 0 ? "" : Strings.displays.rotations[r];
    }
    readonly property var screens: {
        const list = (status.screens ?? []).slice();
        list.sort((a, b) => {
            if (a.embedded !== b.embedded)
                return a.embedded ? -1 : 1;
            const da = String(a.description || "~"), db = String(b.description || "~");
            if (da !== db)
                return da < db ? -1 : 1;
            return a.name < b.name ? -1 : a.name > b.name ? 1 : 0;
        });
        const main = mainId;
        return list.map((sc, i) => {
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
            return Object.assign({}, sc, { number: i + 1, label: labelOf(sc), flags: flags });
        });
    }
    // The card's second name: the model, "Built-in" for the embedded one, or the port.
    function labelOf(sc: var): string {
        if (sc.embedded)
            return Strings.displays.builtIn;
        return String(sc.model || sc.description || sc.name);
    }
    readonly property string mainId: String(draft.main || status.main || "")
    readonly property var screenSet: ({
        key: status.set?.key ?? "",
        ids: status.set?.ids ?? [],
        label: screens.map(sc => sc.embedded ? sc.name : (sc.model || sc.name)).join(" + ")
    })
    function screenById(id: string): var {
        return screens.find(sc => sc.id === id) ?? null;
    }

    // --- the draft (FR-017) -----------------------------------------------------------------------------
    property var draft: ({ screens: {}, main: "" })
    readonly property var fieldsOf: ["enabled", "mode", "scale", "transform", "x", "y", "mirror"]
    readonly property int dirty: {
        let n = Object.keys(draft.screens).reduce((sum, id) => sum + Object.keys(draft.screens[id]).length, 0);
        return n + (draft.main ? 1 : 0);
    }
    property var messages: []
    function say(kind: string, text: string): void {
        messages = messages.concat([{ kind: kind, text: text }]).slice(-4);
    }

    // A change, as a key would make it. Values: enabled true|false; mode "WxH@Hz"; scale, x, y numbers;
    // transform 0–7; mirror an id or "" (none); field "main" with id = the new main screen.
    function set(id: string, field: string, value: var): string {
        const sc = screenById(id);
        if (!sc)
            return `error: unknown screen ${id}`;
        if (field === "main") {
            draft = { screens: draft.screens, main: id };
            return "ok";
        }
        if (!fieldsOf.includes(field))
            return `error: unknown field ${field} (${fieldsOf.join(", ")}, main)`;
        let v = value;
        if (field === "enabled")
            v = value === true || value === "true" || value === "on";
        else if (field === "mode") {
            const m = /^(\d+)x(\d+)@([\d.]+)$/.exec(String(value));
            if (!m)
                return "error: a mode is WxH@Hz";
            v = { w: Number(m[1]), h: Number(m[2]), hz: Number(m[3]) };
        } else if (field === "mirror")
            v = String(value === "none" ? "" : value);
        else {
            v = Number(value);
            if (!Number.isFinite(v))
                return `error: ${field} is a number`;
        }
        const next = Object.assign({}, draft.screens);
        next[id] = Object.assign({}, next[id] ?? {}, { [field]: v });
        draft = { screens: next, main: draft.main };
        return "ok";
    }
    function discard(): string {
        draft = { screens: {}, main: "" };
        return "ok";
    }

    // --- Apply, Keep, Revert, Forget (FR-018 to FR-029) -------------------------------------------------
    property bool applying: false
    // The draft as the compositor side's arrangement: by port, in its fields.
    function arrangement(): var {
        const out = {};
        for (const id of Object.keys(draft.screens)) {
            const sc = screenById(id);
            if (!sc)
                continue;
            const d = draft.screens[id], f = {};
            if (d.enabled !== undefined)
                f.disabled = !d.enabled;
            if (d.mode)
                f.mode = `${d.mode.w}x${d.mode.h}@${d.mode.hz}`;
            if (d.scale !== undefined)
                f.scale = d.scale;
            if (d.transform !== undefined)
                f.transform = d.transform;
            if (d.x !== undefined || d.y !== undefined)
                f.position = `${Math.round(d.x ?? sc.x)}x${Math.round(d.y ?? sc.y)}`;
            if (d.mirror !== undefined)
                f.mirror = d.mirror === "" ? "none" : (screenById(d.mirror)?.name ?? d.mirror);
            out[sc.name] = f;
        }
        const a = { screens: out };
        if (draft.main)
            a.main = screenById(draft.main)?.name ?? "";
        return a;
    }
    function apply(): string {
        if (!available)
            return `error: ${applyReason}`;
        if (dirty === 0)
            return `error: ${Strings.displays.nothingToApply}`;
        applying = true;
        Compositor.displaysTry(arrangement(), trialMs);
        return "ok";
    }
    readonly property int trialMs: 15000
    function keep(): string {
        if (!trial)
            return "error: no trial";
        Compositor.displaysKeep();
        return "ok";
    }
    function revert(): string {
        if (!trial)
            return "error: no trial";
        Compositor.displaysRevert();
        return "ok";
    }
    function forgetSet(): string {
        if (!available)
            return `error: ${applyReason}`;
        Compositor.displaysForgetSet();
        return "ok";
    }
    readonly property var trial: status.trial ?? null
    property var drift: []
    Connections {
        target: Compositor
        function onDisplaysDone(op: string, ok: bool, text: string): void {
            if (op === "try") {
                root.applying = false;
                if (ok)
                    root.draft = { screens: {}, main: "" };
                else
                    root.say("error", text);
            } else if (!ok) {
                root.say("error", text);
            }
            Compositor.refreshDisplays();
        }
    }

    // --- Identify (FR-005; the big numbers are front B's) ------------------------------------------------
    property double identifyUntil: 0
    function identify(): string {
        identifyUntil = Date.now() + 2600;
        return "ok";
    }

    // FR-052: with the tab on screen, read again every 1 s (some changes raise no event).
    Timer {
        interval: 1000
        repeat: true
        running: root.watching && root.supported
        onTriggered: Compositor.refreshDisplays()
    }

    // --- displays dump (contracts/ipc.md) -----------------------------------------------------------------
    function dump(page: var): var {
        const p = page ?? {};
        return {
            available: available,
            reason: reason,
            applyReason: applyReason,
            version: String(status.version ?? ""),
            set: screenSet,
            screens: screens,
            main: mainId,
            draft: draft,
            dirty: dirty,
            messages: messages,
            trial: trial ? Object.assign({}, trial, { shownOn: p.dialogOn ?? [] }) : null,
            base: status.base ?? null,
            drift: drift,
            stateFile: String(status.stateFile ?? ""),
            applying: applying,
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
            root.messages = [];
        }
    }
}
