pragma Singleton

import QtQuick
import Quickshell

// spec 021: the popup card's controller (contracts/janelinha.md, data-model "Janelinha"). One card at a time on all
// screens; the layer (popup/BarPopupLayer.qml) draws it where `screen` and `anchor` say, the content comes from the
// component registered for `kind` (popup/contents/Registry.qml; spec 023 adds its kinds there).
// FRONT 0 SKELETON: the whole interface, and a plain path that opens and closes at once (phase "open" / "closed", no
// animation), so fronts C and D can draw their contents before front B. Front B owns the real phases and timing.
Singleton {
    id: root

    property string kind: ""                     // "" = none open
    property string phase: "closed"              // closed | opening | assembling | open | swapping | closing
    property string screen: ""                   // the screen's name
    property var anchor: null                    // { x, w } in the screen's logical px, or null (centered: DATE)
    property string trigger: ""                  // status:sound, tray:<id>, clock, update, arrow
    property bool byKeyboard: false              // opened by a shortcut or IPC (FR-017, FR-021)
    property string menuItem: ""                 // kind "traymenu": the tray item's id
    readonly property bool interactive: ["assembling", "open", "swapping"].includes(phase)

    // kind -> { component, available: () => bool, trigger: string, order: int }
    property var specs: ({})
    // The Tab ring (FR-020): the registered kinds that exist now, in the bar's order (`order`, then name).
    readonly property var ring: Object.keys(specs).filter(k => specs[k].ring !== false && avail(k))
        .sort((a, b) => (specs[a].order ?? 0) - (specs[b].order ?? 0) || a.localeCompare(b))

    signal opened(string kind)
    signal closed(string kind)
    // the footer's shortcut (and the weather's dash): shell.qml opens SYSTEM there (shell.openSystemAt)
    signal systemRequested(string category, string row)

    function openSystem(footer: var): void {
        if (!footer || !footer.category)
            return;
        closeNow();
        systemRequested(String(footer.category), String(footer.row ?? ""));
    }

    function register(k: string, spec: var): void {
        const next = Object.assign({}, specs);
        next[k] = spec;
        specs = next;
    }
    function avail(k: string): bool {
        const sp = specs[k];
        if (!sp)
            return false;
        try {
            return typeof sp.available !== "function" || sp.available() === true;
        } catch (e) {
            return false;
        }
    }
    function componentOf(k: string): var {
        return specs[k]?.component ?? null;
    }

    // closed → opens; the same one open → closes; another open → swaps (FR-019, FR-020)
    function toggle(k: string, trig: string, scr: string, anc: var): void {
        if (kind === k && phase !== "closing" && (menuItem === "" || trig === trigger))
            close();
        else
            open(k, trig, scr, anc, false);
    }
    function open(k: string, trig: string, scr: string, anc: var, keyboard: bool): void {
        if (!avail(k))
            return;                                  // FR-011: no hardware, no card
        if (Lock.covering)
            return;
        const was = kind;
        trigger = trig ?? "";
        menuItem = k === "traymenu" && String(trig ?? "").startsWith("tray:") ? String(trig).slice(5) : "";
        screen = scr || Compositor.focusedScreen || (Quickshell.screens[0]?.name ?? "");
        anchor = anc ?? null;
        byKeyboard = keyboard === true;
        kind = k;
        phase = "open";                              // skeleton: no opening animation (front B)
        if (was !== "" && was !== k)
            closed(was);
        opened(k);
    }
    function close(): void {
        closeNow();                                  // skeleton: no closing animation (front B)
    }
    function closeNow(): void {
        if (kind === "")
            return;
        const was = kind;
        kind = "";
        phase = "closed";
        trigger = "";
        menuItem = "";
        anchor = null;
        byKeyboard = false;
        closed(was);
    }
    // Tab (+1) / Shift+Tab (−1) on the ring; centered on the focused screen's bar (front B places it on the trigger)
    function step(dir: int): void {
        const r = ring;
        if (r.length === 0 || kind === "")
            return;
        const i = r.indexOf(kind);
        const k = r[((i < 0 ? 0 : i + dir) % r.length + r.length) % r.length];
        if (k !== kind)
            open(k, specs[k]?.trigger ?? "", screen, null, byKeyboard);
    }

    // FR-019: the lock screen never shows a card on top
    Connections {
        target: Lock
        function onCoveringChanged(): void {
            if (Lock.covering)
                root.closeNow();
        }
    }

    // The `popup` field of `hud dump` and `popup dump` (contracts/ipc-dump-e-fixtures.md). `box`, `rows`, `list`,
    // `summary` and `menu` come from the layer (`detail`), which knows the card and its content.
    property var detail: null                    // set by BarPopupLayer: () => ({ box, summary, rows, list, menu, loops })
    function dump(): var {
        if (kind === "")
            return { kind: "", exists: false };
        const d = typeof detail === "function" ? (detail() ?? {}) : {};
        return Object.assign({ kind: kind, phase: phase, screen: screen, trigger: trigger, byKeyboard: byKeyboard, exists: true,
                               box: null, summary: "", rows: [], list: null, menu: null, loops: [] }, d);
    }
}
