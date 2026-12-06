pragma Singleton

import QtQuick
import Quickshell
import "../ds"

// spec 021: the popup card's controller (contracts/janelinha.md, data-model "Janelinha"). One card at a time on all
// screens; the layer (popup/BarPopupLayer.qml) draws it where `screen` and `anchor` say, the content comes from the
// component registered for `kind` (popup/contents/Registry.qml; spec 023 adds its kinds there).
// Front B, the phases (data-model "Transições"):
//   closed ──open──▶ opening (stem 160 → grid 100 → triangles 300) ──▶ assembling ──▶ open
//   open | assembling ──open(other) | Tab──▶ swapping (out 133, empty 67, frame 150, cascade in) ──▶ open
//   any but closed ──Esc | click outside | the same trigger──▶ closing (triangles 230, stem 120) ──▶ closed
//   any ──Lock.covering | the pause menu──▶ closed at once (closeNow)
// The card (popup/BarPopupCard.qml) runs the clocks, on its window's frames, and calls advance() at the end of each
// phase; a watchdog here ends a phase whose card never reports (no layer, a broken shader), so the controller never
// stays half-open. Another trigger during `opening` is kept (`pending`) and becomes a swap once the triangles end
// (it does not restart the opening). Another screen never slides: the card closes here and opens there from scratch.
// With Tokens.instant (Reduce motion) or Popup pace Direct every phase takes 0 ms: open and close happen at once.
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

    // SYSTEM › Top bar (FR-018), read live
    readonly property string openOn: Settings.valueOf("bar.popupOpenOn") === "hover" ? "hover" : "click"
    readonly property string triangles: Settings.valueOf("bar.popupTriangles") === "menu" ? "menu" : "half"
    readonly property string pace: ["menu", "direct"].includes(Settings.valueOf("bar.popupPace")) ? Settings.valueOf("bar.popupPace") : "proportional"
    // every phase at once: Reduce motion (and fixtures' freeze) or Popup pace Direct
    readonly property bool quick: Tokens.instant || pace === "direct"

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

    // Where each trigger was last seen, per screen ({ "<trigger>@<screen>": anchor }): Tab hangs the next card under
    // its trigger when the bar has shown it once (else centered).
    property var anchors: ({})
    // A swap asked for while the card was still opening (done when the triangles end).
    property var pending: null
    // Counts every opening and swap, so the card restarts its clock even when the kind repeats (close, open again).
    property int serial: 0
    // When the last opening or swap was asked for (ms, the clock of this process): the lab measures the card's marks
    // against it (SC-012).
    property real at: 0
    property real closingAt: 0                   // and when the last closing began

    // closed → opens; the same one open → closes; another open → swaps (FR-019, FR-020)
    function toggle(k: string, trig: string, scr: string, anc: var): void {
        // the same kind on the same screen closes; the app menu only from the same item (another item swaps)
        if (kind === k && phase !== "closing" && (!scr || scr === screen) && (k !== "traymenu" || !trig || trig === trigger))
            close();
        else
            open(k, trig, scr, anc, false);
    }
    function open(k: string, trig: string, scr: string, anc: var, keyboard: bool): void {
        if (!avail(k))
            return;                                  // FR-011: no hardware, no card
        if (Lock.covering)
            return;
        const s = scr || Compositor.focusedScreen || (Quickshell.screens[0]?.name ?? "");
        const t = trig ?? "";
        if (anc && t !== "") {
            const m = Object.assign({}, anchors);
            m[`${t}@${s}`] = anc;
            anchors = m;
        }
        hoverOpened = false;
        // the same card, from the same trigger and screen: stays as it is
        if (kind === k && t === trigger && s === screen && phase !== "closing" && phase !== "closed") {
            pending = null;
            return;
        }
        if (phase === "opening" && kind !== "" && s === screen) {
            pending = { kind: k, trigger: t, screen: s, anchor: anc ?? null, byKeyboard: keyboard === true };
            return;
        }
        const swap = kind !== "" && (phase === "assembling" || phase === "open" || phase === "swapping") && s === screen;
        apply(k, t, s, anc, keyboard, swap ? "swapping" : "opening");
    }
    function apply(k: string, t: string, s: string, anc: var, keyboard: bool, next: string): void {
        const was = phase === "closing" || phase === "closed" ? "" : kind;
        pending = null;
        trigger = t;
        menuItem = k === "traymenu" && t.startsWith("tray:") ? t.slice(5) : "";
        screen = s;
        anchor = anc ?? null;
        byKeyboard = keyboard === true;
        kind = k;
        at = Date.now();
        serial++;
        phase = quick ? "open" : next;
        if (was !== "" && was !== k)
            closed(was);
        opened(k);
    }
    function close(): void {
        if (kind === "")
            return;
        if (quick) {
            closeNow();
            return;
        }
        pending = null;
        hoverOpened = false;
        hoverOpen.stop();
        hoverClose.stop();
        if (phase !== "closing") {
            closingAt = Date.now();
            phase = "closing";
        }
    }
    function closeNow(): void {
        pending = null;
        hoverOpened = false;
        hoverOpen.stop();
        hoverClose.stop();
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
    // The card says a phase ended (only the phase it was told about: a late call changes nothing).
    function advance(from: string, to: string): void {
        if (phase !== from || kind === "")
            return;
        if (to === "closed") {
            closeNow();
            return;
        }
        if (from === "opening" && pending) {
            const p = pending;
            if (avail(p.kind)) {
                apply(p.kind, p.trigger, p.screen, p.anchor, p.byKeyboard, "swapping");
                return;
            }
            pending = null;
        }
        phase = to;
    }
    // Tab (+1) / Shift+Tab (−1) on the ring; under the next trigger when the bar showed it on this screen
    function step(dir: int): void {
        const r = ring;
        if (r.length === 0 || kind === "" || phase === "closing")
            return;
        const i = r.indexOf(kind);
        const k = r[((i < 0 ? 0 : i + dir) % r.length + r.length) % r.length];
        if (k === kind)
            return;
        const t = specs[k]?.trigger ?? "";
        open(k, t, screen, anchors[`${t}@${screen}`] ?? null, byKeyboard);
    }

    // The watchdog: a phase that runs past its longest time ends here (a card that never reports).
    Timer {
        id: watchdog
        interval: 2500
        onTriggered: {
            if (root.phase === "closing")
                root.closeNow();
            else if (["opening", "assembling", "swapping"].includes(root.phase)) {
                if (root.phase === "opening" && root.pending)
                    root.advance("opening", "assembling");
                else
                    root.phase = "open";
            }
        }
    }
    onPhaseChanged: {
        if (phase === "open" || phase === "closed")
            watchdog.stop();
        else
            watchdog.restart();
    }
    onSerialChanged: if (phase !== "open" && phase !== "closed") watchdog.restart()

    // Open on: Hover (FR-018). A trigger calls hoverEnter when the pointer comes in and hoverLeave when it goes; the
    // card calls cardHover. Still 250 ms on a trigger opens (or swaps); 500 ms outside the trigger and the card closes a
    // card that the hover opened. A click still works as with Click.
    property bool hoverOpened: false
    property var hoverWant: null
    function hoverEnter(k: string, trig: string, scr: string, anc: var): void {
        if (openOn !== "hover")
            return;
        hoverClose.stop();
        hoverWant = { kind: k, trigger: trig, screen: scr, anchor: anc };
        if (kind === k && trigger === trig)
            return;
        hoverOpen.restart();
    }
    function hoverLeave(): void {
        hoverOpen.stop();
        if (openOn === "hover" && hoverOpened && kind !== "")
            hoverClose.restart();
    }
    function cardHover(inside: bool): void {
        if (inside)
            hoverClose.stop();
        else if (openOn === "hover" && hoverOpened && kind !== "")
            hoverClose.restart();
    }
    Timer {
        id: hoverOpen
        interval: Tokens.motion.popupHoverOpen
        onTriggered: {
            const w = root.hoverWant;
            if (!w || root.openOn !== "hover")
                return;
            const fresh = root.kind === "" || root.phase === "closing";
            const keep = root.hoverOpened;
            root.open(w.kind, w.trigger, w.screen, w.anchor, false);
            if (root.kind === w.kind)
                root.hoverOpened = fresh || keep;
        }
    }
    Timer {
        id: hoverClose
        interval: Tokens.motion.popupHoverClose
        onTriggered: if (root.hoverOpened) root.close()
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
                               box: null, summary: "", rows: [], list: null, menu: null, loops: [], at: at, closingAt: closingAt }, d);
    }
}
