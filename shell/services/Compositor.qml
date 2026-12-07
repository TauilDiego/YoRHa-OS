pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "compositor/displays.js" as DisplaysJs

// Compositor adapter (specs/007-menu-de-pausa/contracts/compositor.md): the facade, the only thing
// the UI uses. It owns what doesn't depend on the compositor: the fixtures ("workspaces" { existing,
// focused }, "activeWindow", "windows"), the validation of every action, `lastWindowAction`, the
// bar's workspace rule and the revisions. The live state and the actions come from one backend in
// compositor/, chosen once at start-up from the environment and created by a Loader, so only the
// chosen file is loaded (only HyprlandBackend.qml imports Quickshell.Hyprland):
//   1. NIER_COMPOSITOR (hyprland | niri | mango | none) forces one, for tests;
//   2. HYPRLAND_INSTANCE_SIGNATURE → Hyprland;
//   3. NIRI_SOCKET → Niri;
//   4. XDG_CURRENT_DESKTOP containing "mango" → Mango;
//   5. none of them → NullBackend (empty lists, actions refused), with a warning.
// Niri and Mango have no backend yet (study 009, S5): they get the NullBackend, with a warning.
//
// Reactivity: workspacesFor() reads every property it depends on (the backend's workspaces, its
// active workspace, the fixture), so a binding that calls it re-evaluates by itself. `revision`
// also increases on every change, for consumers that cache the result.
Singleton {
    id: root

    // --- the backend -------------------------------------------------------------------------------
    readonly property var backendFiles: ({ hyprland: "HyprlandBackend.qml", none: "NullBackend.qml" })
    // YORHA_COMPOSITOR forces a backend (tests); the lab's older NIER_COMPOSITOR still works (spec 014).
    readonly property string forcedCompositor: String(Quickshell.env("YORHA_COMPOSITOR") || Quickshell.env("NIER_COMPOSITOR") || "")
    readonly property string backendWanted: {
        const forced = root.forcedCompositor.toLowerCase();
        if (forced !== "")
            return forced;
        if (String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== "")
            return "hyprland";
        if (String(Quickshell.env("NIRI_SOCKET") ?? "") !== "")
            return "niri";
        if (/mango/i.test(String(Quickshell.env("XDG_CURRENT_DESKTOP") ?? "")))
            return "mango";
        return "none";
    }
    readonly property string backendFile: backendFiles[backendWanted] ?? backendFiles.none
    readonly property var backend: backendLoader.item
    readonly property string backendName: backend?.name ?? "none"
    // U13: a global shortcut of the compositor ("pause", "settings"), when the backend has them.
    signal shortcut(string name)
    // U13 (audit D-04): a key typed while the menu opens, caught by the compositor (see the backend).
    signal menuKey(string name)
    function endKeyCapture(): void {
        if (backend && typeof backend.endKeyCapture === "function")
            backend.endKeyCapture();
    }
    Connections {
        target: root.backend
        ignoreUnknownSignals: true
        function onShortcut(name: string): void {
            root.shortcut(name);
        }
        function onMenuKey(name: string): void {
            root.menuKey(name);
        }
    }

    // --- spec 019: the SYSTEM rows that depend on the compositor (contracts/compositor-adapter.md) ------
    // Can this compositor do `cap`? A row that `requires` it disappears otherwise (FR-045). The real
    // backend's answer: the fixtures' fixed capabilities below are about the windows. Under the "input"
    // fixture the keyboard ones are true; under "monitors" or "displays", monitorSet (spec 018; its
    // monitorInfo, the read-only rows' capability, left with them: Q4 of the 018 plan).
    readonly property var keyboardCapabilities: ["keyboardLayouts", "keyboardOptions", "shortcutsList"]
    function supports(cap: string): bool {
        if (cap === "monitorSet" && root.fixedDisplays)       // spec 018 (FR-062): nothing is applied
            return true;
        if (keyboardCapabilities.includes(cap) && Fixtures.has("input"))
            return true;
        return backend?.capabilities?.[cap] === true;
    }
    readonly property string sessionId: backend?.sessionId ?? ""
    // { repeatDelay, repeatRate, kbOptions, kbLayout }: the fixture's, or the last read (null before it)
    readonly property var configValues: {
        if (!Fixtures.has("input"))
            return backend?.configValues ?? null;
        const f = Fixtures.get("input") ?? {};
        return { repeatDelay: f.repeatDelay, repeatRate: f.repeatRate, kbOptions: String(f.kbOptions ?? ""), kbLayout: String(f.kbLayout ?? "") };
    }
    // A read of the file's values just ended: `errors` is what the compositor says about the file.
    signal configRead(var values, string trigger, var errors)
    // A setConfigValues ended; a refused one says why, for the row's card (FR-002).
    signal configWriteDone(bool ok, string error)
    function readConfig(trigger: string): void {
        backend?.readConfig(trigger);
    }
    // "ok", or "error: …" when nothing was sent. With fixtures nothing reaches the system (FR-009).
    function setConfigValues(map: var): string {
        if (Fixtures.active)
            return "error: fixtures are active";
        return backend ? backend.setConfigValues(map) : "error: no compositor";
    }
    // The product's shortcuts: [{ id, keys, usesMod }]; the modifier, "" if the compositor didn't say.
    // Under the fixture, its `modifier` (null = didn't say); etapa 1C reads them through here.
    readonly property var shortcuts: backend?.shortcuts ?? []
    readonly property string shortcutModifier: Fixtures.has("input")
        ? String(Fixtures.get("input")?.modifier ?? "")
        : (backend?.shortcutModifier ?? "")
    Connections {
        target: root.backend
        ignoreUnknownSignals: true
        function onConfigRead(values: var, trigger: string, errors: var): void {
            root.configRead(values, trigger, errors);
        }
        function onConfigWriteDone(ok: bool, error: string): void {
            root.configWriteDone(ok, error);
        }
    }
    // --- end spec 019 ---------------------------------------------------------------------------------

    // --- spec 017: the lock screen, the screen power and the lid (contracts/adaptador.md) ---------------
    // Capabilities sessionLock, screenPower and lidSwitch come through supports(). The WlSessionLock itself
    // is Wayland (ext-session-lock-v1), not the compositor's IPC: sessionLock says the backend guarantees
    // what the 017 needs on top (the restore option, read below).
    // misc:allow_session_lock_restore in effect; false while unknown and on a compositor without it.
    readonly property bool lockRestore: backend?.lockRestore === true
    readonly property bool lockRestoreKnown: backend?.lockRestoreKnown === true
    signal lockRestoreRead()
    // The screen in focus, by name (where the lock screen's cards go, FR-059).
    readonly property string focusedScreen: focusedMonitor        // (main dropped focusedMonitorInfo with the 018)
    // "ok", or "error: …". With fixtures nothing reaches the compositor (FR-071).
    function setScreenPower(on: bool, screens: var): string {
        if (Fixtures.active)
            return "error: fixtures are active";
        return backend && typeof backend.setScreenPower === "function" ? backend.setScreenPower(on, screens) : "error: no compositor";
    }
    readonly property var screenPowerStates: backend?.screenPowerStates ?? ({})
    // Read the screens' power again (Never sleep's guard over a closed lid: Hyprland turns a screen on by itself
    // on a key or motion, amendment of 12.11, FR-082).
    function refreshScreenPower(): void {
        if (!Fixtures.active && backend && typeof backend.refreshScreenPower === "function")
            backend.refreshScreenPower();
    }
    // { closed, offByLid, personBind, device, hasLid, inner, otherOn, registered, last } from the compositor side of
    // the lid (front C: the lid file yorha-displays.lua writes), or null without it.
    readonly property var lidState: backend?.lidState ?? null
    Connections {
        target: root.backend
        ignoreUnknownSignals: true
        function onLockRestoreRead(): void {
            root.lockRestoreRead();
        }
    }
    // --- end spec 017 ---------------------------------------------------------------------------------

    // --- spec 018: the DISPLAYS tab (contracts/adaptador.md, data-model.md) ----------------------------
    // `displays` is the DisplaysStatus: the backend's last read, or the fixtures'. `available` false with
    // `reason` a code: "none" (no compositor side in this backend), "missing" (the include isn't loaded),
    // "version" (another version of it), "unreadable" (its answer didn't parse); the text is the tab's
    // (Strings.displays.reasons). Under the `displays` or `monitors` fixture monitorSet is true and nothing
    // reaches the compositor: a try changes only this memory, and the fixture's scenario answers
    // ("no-include", "unreadable-state", "refused-mode": every field but the mode takes; "mode-gone" and
    // "twins" are data). The requests never throw; each one ends in displaysDone(op, ok, text).
    readonly property bool fixedDisplays: Fixtures.has("displays") || Fixtures.has("monitors")
    readonly property var displays: fixedDisplays ? fixtureDisplays : (backend?.displays ?? DisplaysJs.empty("none"))
    property bool displaysWatching: false                // Displays.qml: the tab is on screen (FR-052)
    signal displaysRead(var status)
    signal displaysDone(string op, bool ok, string text)
    Binding {
        target: root.backend
        when: root.backend !== null && !root.fixedDisplays
        property: "displaysWatching"
        value: root.displaysWatching
    }
    Connections {
        target: root.backend
        ignoreUnknownSignals: true
        enabled: !root.fixedDisplays
        function onDisplaysRead(status: var): void {
            root.displaysRead(status);
        }
        function onDisplaysDone(op: string, ok: bool, text: string): void {
            root.displaysDone(op, ok, text);
        }
    }
    function refreshDisplays(): void {
        if (fixedDisplays)
            Qt.callLater(() => root.displaysRead(root.fixtureDisplays));
        else
            backend?.refreshDisplays();
    }
    // arrangement = { screens: { "<port>": { mode, scale, position, transform, disabled, mirror } }, main }
    function displaysTry(arrangement: var, ms: int): void {
        if (fixedDisplays)
            fixtureTry(arrangement, ms);
        else if (backend)
            backend.displaysTry(arrangement, ms);
    }
    function displaysKeep(): void {
        if (fixedDisplays)
            fixtureEnd("keep");
        else
            backend?.displaysKeep();
    }
    function displaysRevert(): void {
        if (fixedDisplays)
            fixtureEnd("revert");
        else
            backend?.displaysRevert();
    }
    function displaysForgetSet(): void {
        if (fixedDisplays) {
            fixtureMemory = Object.assign({}, fixtureMemory, { saved: {} });
            Qt.callLater(() => root.displaysDone("forget", true, "ok 0"));
        } else {
            backend?.displaysForgetSet();
        }
    }
    function focusMonitor(name: string): void {
        if (!Fixtures.active)
            backend?.focusMonitor(name);
    }

    // The fixtures' memory: { applied: { port: fields }, saved: { port: fields }, trial, before }.
    property var fixtureMemory: ({ applied: {}, saved: {}, trial: null, before: null })
    property int fixtureClock: 0                         // ticks while a fixture trial counts down
    readonly property string fixtureScenario: String(Fixtures.get("displays")?.scenario ?? "")
    function withFields(sc: var, f: var, scenario: string): var {
        const o = Object.assign({}, sc);
        if (f.mode !== undefined && scenario !== "refused-mode") {
            const m = DisplaysJs.parseMode(f.mode);
            if (m)
                o.mode = { w: m.w, h: m.h, hz: m.hz };
        }
        if (f.scale !== undefined)
            o.scale = f.scale;
        if (f.transform !== undefined)
            o.transform = f.transform;
        if (typeof f.position === "string") {
            const p = /^(-?\d+)x(-?\d+)$/.exec(f.position);
            if (p) {
                o.x = Number(p[1]);
                o.y = Number(p[2]);
            }
        }
        if (f.disabled !== undefined)
            o.enabled = !f.disabled;
        if (f.mirror !== undefined)
            o.mirrorOf = f.mirror === "none" ? "" : f.mirror;
        const size = DisplaysJs.logical(o.mode.w, o.mode.h, o.scale, o.transform);
        o.lw = size.lw;
        o.lh = size.lh;
        return o;
    }
    readonly property var fixtureDisplays: {
        const d = Fixtures.get("displays") ?? {};
        const st = d.status ?? {};
        const scenario = fixtureScenario;
        const mem = fixtureMemory;
        void fixtureClock;
        let screens;
        if (Array.isArray(st.screens)) {
            screens = st.screens.map(x => {
                const sc = DisplaysJs.screenFromMonitor({
                    name: x.name, description: x.description, make: x.make, model: x.model, serial: x.serial,
                    embedded: x.embedded, disabled: x.enabled === false, mirrorOf: x.mirrorOf || "none",
                    width: x.mode?.w, height: x.mode?.h, refreshRate: x.mode?.hz, availableModes: x.modes ?? [],
                    scale: x.scale, transform: x.transform, x: x.x, y: x.y, focused: x.focused
                }, {});
                sc.id = String(x.id ?? "");
                sc.saved = x.saved ?? null;
                sc.fileRule = DisplaysJs.fileRuleOf(x.fileRule);
                sc.substitute = x.substitute ?? null;
                return sc;
            });
        } else {
            screens = DisplaysJs.screensFromMonitors(Fixtures.get("monitors") ?? []);
        }
        screens = screens.map(sc => {
            let o = mem.applied[sc.name] ? withFields(sc, mem.applied[sc.name], scenario) : sc;
            if (mem.saved[sc.name])
                o = Object.assign({}, o, { saved: Object.assign({}, o.saved ?? {}, mem.saved[sc.name]) });
            return o;
        });
        DisplaysJs.assignIds(screens);
        const t = mem.trial;
        return Object.assign(DisplaysJs.empty(""), {
            available: scenario !== "no-include",
            reason: scenario === "no-include" ? "missing" : "",
            version: scenario === "no-include" ? "" : "1",
            set: st.set ?? DisplaysJs.setOf(screens),
            screens: screens,
            main: String(st.main ?? ""),
            trial: t ? { deadline: t.deadline, remaining_ms: Math.max(0, t.since + t.ms - Date.now()), ms: t.ms, arrangement: t.arrangement,
                         main: t.main ?? null, since: t.since, forget: false } : null,
            stateFile: scenario === "unreadable-state" ? "unreadable" : String(st.stateFile ?? "ok"),
            stateError: scenario === "unreadable-state" ? "unreadable: (fixture)" : ""
        });
    }
    function fixtureTry(arrangement: var, ms: int): void {
        const a = arrangement?.screens ?? {};
        const names = Object.keys(a);
        const known = fixtureDisplays.screens.map(x => x.name);
        let err = "";
        if (fixtureScenario === "no-include")
            err = "error: the compositor side is missing or of another version";
        else if (DisplaysJs.luaArrangement(arrangement) === "")
            err = "error: a screen name or value can't go in the command";
        else if (names.some(n => !known.includes(n)))
            err = `error: unknown screen ${names.find(n => !known.includes(n))}`;
        if (err !== "") {
            Qt.callLater(() => root.displaysDone("try", false, err));
            return;
        }
        const t = Number.isInteger(ms) && ms >= 1000 && ms <= 60000 ? ms : 15000;
        const mem = fixtureMemory;
        const before = mem.trial ? mem.before : mem.applied;
        const applied = Object.assign({}, before);
        for (const n of names)
            applied[n] = Object.assign({}, applied[n] ?? {}, a[n]);
        fixtureMemory = { applied: applied, saved: mem.saved, before: before,
                          trial: { since: Date.now(), ms: t, deadline: Math.floor(Date.now() / 1000 + t / 1000), arrangement: a, main: arrangement?.main } };
        fixtureTimer.interval = t;
        fixtureTimer.restart();
        fixtureTick.start();
        Qt.callLater(() => root.displaysDone("try", true, `ok ${names.length}`));
    }
    function fixtureEnd(op: string): void {
        const mem = fixtureMemory;
        fixtureTimer.stop();
        fixtureTick.stop();
        if (!mem.trial) {
            Qt.callLater(() => root.displaysDone(op, false, "error: no trial (reverted or none)"));
            return;
        }
        if (op === "keep") {
            const saved = Object.assign({}, mem.saved);
            for (const n of Object.keys(mem.trial.arrangement))
                saved[n] = Object.assign({}, saved[n] ?? {}, mem.trial.arrangement[n]);
            fixtureMemory = { applied: mem.applied, saved: saved, trial: null, before: null };
        } else {
            fixtureMemory = { applied: mem.before ?? {}, saved: mem.saved, trial: null, before: null };
        }
        if (op !== "timeout")
            Qt.callLater(() => root.displaysDone(op, true, "ok"));
        Qt.callLater(() => root.displaysRead(root.fixtureDisplays));
    }
    Timer {
        id: fixtureTimer
        onTriggered: root.fixtureEnd("timeout")
    }
    Timer {
        id: fixtureTick
        interval: 100
        repeat: true
        onTriggered: root.fixtureClock++
    }
    onFixedDisplaysChanged: fixtureMemory = { applied: {}, saved: {}, trial: null, before: null }
    // --- end spec 018 ---------------------------------------------------------------------------------

    // --- spec 019, luz-noturna: the night light (contracts/compositor-adapter.md, FR-062 to FR-066) -----
    // nightLightSet(kelvin): 0 = normal (the product's hyprsunset stops), > 0 = warm at that temperature
    // (started, or retuned over its IPC). nightLightState = { running, pid, kelvin, error, tries, ready }:
    // `pid` is the product's own (SysNight never counts it as somebody else's), `ready` is false until
    // the orphan check is done. Under any fixture nothing runs (FR-066): SysNight keeps the request
    // itself, and a fixture that comes in stops what was running.
    readonly property var nightLightState: backend?.nightLightState
        ?? ({ running: false, pid: 0, kelvin: 0, error: "", tries: 0, ready: true })
    function nightLightSet(kelvin: int): void {
        if (!Fixtures.active && backend && typeof backend.nightLightSet === "function")
            backend.nightLightSet(kelvin);
    }
    function nightLightRefresh(): void {
        if (!Fixtures.active && backend && typeof backend.nightLightRefresh === "function")
            backend.nightLightRefresh();
    }
    function nightLightCleanup(): void {
        if (!Fixtures.active && backend && typeof backend.nightLightCleanup === "function")
            backend.nightLightCleanup();
    }
    Connections {
        target: Fixtures
        function onActiveChanged(): void {
            if (Fixtures.active && root.backend && typeof root.backend.nightLightSet === "function")
                root.backend.nightLightSet(0);
            root.nightLightCleanup();
        }
    }
    // --- end spec 019, luz-noturna ----------------------------------------------------------------------

    // What the compositor can do (contracts/compositor.md §3). Under the "windows" fixture,
    // Hyprland's, so the reference images don't depend on the session the tests run in.
    readonly property var hyprlandCapabilities: ({
        workspaceModel: "numbered", canFloat: true, canMoveToWorkspace: true,
        actsOnAnyWindow: true, hasGeometry: "rect", fullscreenKnown: true
    })
    readonly property var capabilities: fixedWindows ? hyprlandCapabilities : (backend?.capabilities ?? ({
        workspaceModel: "numbered", canFloat: false, canMoveToWorkspace: false,
        actsOnAnyWindow: false, hasGeometry: "none", fullscreenKnown: false
    }))

    Loader {
        id: backendLoader
        source: Qt.resolvedUrl(`compositor/${root.backendFile}`)
        // A warning when the session's compositor has no backend (or none was found); forcing
        // "none" on purpose (NIER_COMPOSITOR=none, tests) is only noted.
        onLoaded: {
            const forced = root.forcedCompositor !== "";
            if (root.backendWanted !== item.name)
                console.warn(`compositor: no backend for "${root.backendWanted}", using "${item.name}" (empty lists, no actions)`);
            else if (item.name === "none" && !forced)
                console.warn("compositor: no known compositor (Hyprland, Niri, Mango), using \"none\" (empty lists, no actions)");
            else
                console.info(`compositor: backend ${item.name}`);
            root.nightLightCleanup();            // spec 019, luz-noturna: an orphan first
        }
    }

    // --- spec 013, front C: the keyboard layouts (Keyboard › Layouts, research R6; spec 019, FR-040) ----
    // What the compositor has now. Settings.kbLayouts is what the person asked for: the menu's value, or
    // else shell.json's `kbLayouts`. It goes to the compositor when it changes. After a reload or a login,
    // a saved value comes back through FileWins, only while the two files didn't change; shell.json's is
    // the person's file, so it always comes back: that is how the row stays true. [] = leave the
    // compositor's own layout. The fixtures' capabilities don't apply here: the real backend's do.
    readonly property var keyboardLayouts: {
        const s = root.configValues?.kbLayout ?? "";
        return s === "" ? [] : s.split(",");
    }
    // spec 021 (front A, FR-009): the index in keyboardLayouts of the layout in use (-1 = not known), for the
    // bar's layout icon; the backend reads it again on each switch.
    readonly property int keyboardLayoutIndex: backend?.keyboardLayoutIndex ?? -1
    readonly property bool canSetKeyboardLayouts: backend?.capabilities?.keyboardLayouts === true
    // The list goes to the compositor only when it differs from what the compositor has, or is about to
    // have (configValues already holds a write on its way): every write of kb_layout sends Hyprland back
    // to the first layout, and Settings.kbLayouts signals a change whenever SettingsState is read again
    // (a new array, the same names). `backToFile`: with the saved list removed and nothing in
    // shell.json, the file's list as the compositor read it (FileWins' base for this session) comes back.
    function applyKeyboardLayouts(backToFile: bool): string {
        if (Fixtures.active)
            return "ok";
        let want = (Settings.kbLayouts ?? []).join(",");
        if (want === "" && backToFile && root.configValues) {
            const base = SettingsState.get("fileBase.compositor", null);
            if (base?.session === root.sessionId)
                want = String(base?.values?.kbLayout ?? "");
        }
        if (want === "" || want === root.configValues?.kbLayout)
            return "ok";
        if (!canSetKeyboardLayouts)
            return "error: this compositor can't set the keyboard layouts";
        return backend.setKeyboardLayouts(want.split(","));
    }
    Connections {
        target: Settings
        function onKbLayoutsChanged(): void {
            root.applyKeyboardLayouts(true);
        }
    }
    // After a reload or at the start, only shell.json's list (a saved one is FileWins'); never the
    // file's base here, which this read may be about to replace.
    onConfigRead: (values, trigger, errors) => {
        if (trigger !== "poll" && !SettingsState.has("input.kbLayouts"))
            root.applyKeyboardLayouts(false);
    }
    // --- end front C ---------------------------------------------------------------------------------

    // The backend's monitors: first the focused one, then the scales, so a handler of
    // monitorScalesChanged (a pop-up waiting to open) already reads the new focusedMonitor.
    Connections {
        target: root.backend
        function onMonitorsChanged(): void {
            const out = {};
            for (const m of root.backend.monitors) {
                out[m.name] = m.scale;
                if (m.focused)
                    root.liveFocusedMonitor = m.name;
            }
            root.monitorScales = out;
        }
        function onChanged(): void {
            root.bump();
        }
    }

    // --- monitors ----------------------------------------------------------------------------------
    readonly property bool fixedWorkspaces: Fixtures.has("workspaces")
    property int fixedFocus: 0          // focus(index) under the fixture; 0 = the fixture's own
    property int revision: 0

    // Each monitor's fractional scale ({ name: scale }): Qt reports only the integer buffer
    // scale, so hairline primitives snap to physical pixels with this (via Tokens.monitorScales).
    // Refreshed at start and on monitor/config events (by the backend).
    property var monitorScales: ({})

    // The output that has the focus. Pop-ups open there. With fixtures, the first screen, so
    // screenshots don't depend on where the pointer is.
    property string liveFocusedMonitor: ""
    readonly property string focusedMonitor: Fixtures.active
        ? (Quickshell.screens[0]?.name ?? "")
        : liveFocusedMonitor

    // Re-read the monitors now (e.g. right before opening a pop-up).
    function refreshFocusedMonitor(): void {
        backend?.refresh("monitors");
    }

    readonly property string activeTitle: Fixtures.has("activeWindow")
        ? String(Fixtures.get("activeWindow") ?? "")
        : (backend?.activeTitle ?? "")

    // --- spec 008: a full-screen window in focus (R11) holds transmissions (FR-027) --------------------
    // The backend reads it (Hyprland: `hyprctl activewindow -j`, re-read on the fullscreen, active
    // window and workspace events); false when the compositor can't tell (fullscreenKnown = false).
    // Fixture: notifications.fullscreen.
    readonly property bool focusedFullscreen: Fixtures.has("notifications")
        ? (Fixtures.get("notifications")?.fullscreen === true)
        : (backend?.capabilities?.fullscreenKnown === true && backend.fullscreen === true)
    function refreshFullscreen(): void {
        backend?.refresh("fullscreen");
    }
    // --- end spec 008 ----------------------------------------------------------------------------------

    // --- the bar's workspaces ----------------------------------------------------------------------
    // Tabs for one monitor, in the shape the bar has always read ({ id, exists, focused, monitor },
    // id = the workspace's index): 1..max(5, highest existing, focused), only indexes ≥ 1. With a
    // "dynamic" model (Niri), only the ones that exist on the monitor, without filling up to 5.
    function workspacesFor(monitorName: string): var {
        let existing = [];
        let focusedId = 0;
        const owner = {};
        const dynamic = !fixedWorkspaces && capabilities.workspaceModel === "dynamic";
        if (fixedWorkspaces) {
            const f = Fixtures.get("workspaces") ?? {};
            existing = (Array.isArray(f.existing) ? f.existing : []).map(Number);
            focusedId = fixedFocus > 0 ? fixedFocus : Number(f.focused) || 0;
        } else if (backend) {
            for (const ws of backend.workspaces) {
                if (ws.index >= 1 && (!dynamic || ws.monitor === monitorName)) {
                    existing.push(ws.index);
                    owner[ws.index] = ws.monitor;
                }
            }
            focusedId = backend.activeIndexOn(monitorName);
        }
        existing = existing.filter(id => Number.isInteger(id) && id >= 1);
        const last = dynamic ? Math.max(0, focusedId, ...existing) : Math.max(5, focusedId, ...existing);
        const list = [];
        for (let id = 1; id <= last; id++) {
            if (dynamic && !existing.includes(id))
                continue;
            list.push({
                id: id,
                exists: existing.includes(id),
                focused: id === focusedId,
                monitor: owner[id] || monitorName
            });
        }
        return list;
    }

    // Go to workspace `index` of the focused monitor; only the fixed focus while the "workspaces"
    // fixture is active.
    function focus(index: int): void {
        if (index < 1)
            return;
        if (fixedWorkspaces) {
            fixedFocus = index;
            return;
        }
        const ws = (backend?.workspaces ?? []).find(w => w.index === index);
        backend?.focusWorkspace(ws ? ws.key : String(index));
    }

    function bump(): void {
        revision++;
    }

    // --- spec 007: windows and workspaces (contracts/services.md, contracts/compositor.md) ---------
    // windows: [Window] { id (opaque; Hyprland: the 0x… address), address (a synonym of id while the
    // pause menu migrates), appClass, title, workspaceKey, workspace (its index, -1 = special),
    // workspaceName, monitor, floating, focused, focusOrder (0 = focused), fullscreen, rect { x, y,
    // w, h } (logical px, relative to the monitor) or null, column or null, and x, y, w, h (rect's,
    // flat) }.
    // Fixture "windows": the path of a file (pause-fixtures.schema.json, windowsFile); its windows
    // live in memory, so the actions change them there and nothing reaches the compositor.
    readonly property bool fixedWindows: Fixtures.has("windows")
    readonly property string windowsFixturePath: fixedWindows ? Fixtures.resolve(String(Fixtures.get("windows") ?? "")) : ""
    property var fixedWindowList: []
    property var fixedMonitorList: []
    property string windowsError: ""
    property int windowsRevision: 0
    property var lastWindowAction: null          // { kind, id, address, workspace }

    readonly property var windows: fixedWindows ? fixedWindowList : (backend?.windows ?? [])
    // [{ name, x, y, w, h (logical), scale, focused }]
    readonly property var monitorList: fixedWindows ? fixedMonitorList : (backend?.monitors ?? [])
    // [Workspace] { key, index, label, monitor, focused, exists, windows: [id] } (id and name too,
    // as synonyms of index and label).
    readonly property var workspaceList: {
        if (!fixedWindows)
            return (backend?.workspaces ?? []).map(ws => Object.assign({ id: ws.index, name: ws.label }, ws));
        const by = {};
        for (const w of fixedWindowList) {
            const key = w.workspaceKey;
            by[key] = by[key] ?? {
                key: key, index: w.workspace, label: w.workspaceName, id: w.workspace, name: w.workspaceName,
                monitor: w.monitor, focused: false, exists: true, windows: []
            };
            by[key].windows.push(w.id);
            if (w.focused)
                by[key].focused = true;
        }
        return Object.values(by).sort((a, b) => (a.index < 0 ? 99 : a.index) - (b.index < 0 ? 99 : b.index));
    }

    onWindowsChanged: if (!fixedWindows) windowsRevision++

    function windowAt(id: string): var {
        return windows.find(w => w.id === id) ?? null;
    }

    // One window object in the shape above, from a fixture entry.
    function fixtureWindow(w: var, i: int): var {
        const ws = Number(w.workspace);
        const rect = { x: Number(w.x) || 0, y: Number(w.y) || 0, w: Math.max(1, Number(w.w) || 1), h: Math.max(1, Number(w.h) || 1) };
        const name = String(w.workspaceName ?? (ws < 0 ? "special" : String(ws)));
        return {
            id: String(w.address), address: String(w.address), appClass: String(w.class ?? ""), title: String(w.title ?? ""),
            workspaceKey: ws < 0 ? name : String(ws), workspace: ws, workspaceName: name,
            monitor: String(w.monitor ?? ""), floating: w.floating === true, focused: w.focused === true,
            focusOrder: w.focused === true ? 0 : i + 1, fullscreen: false,
            rect: rect, column: null, x: rect.x, y: rect.y, w: rect.w, h: rect.h
        };
    }

    function loadWindowsFixture(text: string): void {
        try {
            const d = JSON.parse(text);
            if (!Array.isArray(d?.monitors) || d.monitors.length === 0 || !Array.isArray(d.windows))
                throw new Error("needs monitors and windows");
            fixedMonitorList = d.monitors.map(m => ({ name: String(m.name), x: 0, y: 0, w: Number(m.w), h: Number(m.h), scale: 1, focused: m.focused === true }));
            fixedWindowList = d.windows.map((w, i) => fixtureWindow(w, i));
            windowsError = "";
        } catch (e) {
            failWindows(`${windowsFixturePath}: ${e}`);
        }
        windowsRevision++;
    }

    function failWindows(reason: string): void {
        console.warn(`compositor: windows fixture unusable, ${reason}`);
        fixedWindowList = [];
        fixedMonitorList = [];
        windowsError = "unavailable";
    }

    FileView {
        id: windowsFixture
        path: root.windowsFixturePath
        printErrors: false
        blockLoading: true
        onLoaded: root.loadWindowsFixture(text())
        onLoadFailed: root.failWindows(`cannot read ${path}`)
    }
    onFixedWindowsChanged: {
        windowsError = "";
        lastWindowAction = null;
        windowsRevision++;
    }

    // Back to the fixture file's windows (a fixture loaded again, `pause reset`).
    function resetWindowsFixture(): void {
        if (fixedWindows)
            windowsFixture.reload();
        lastWindowAction = null;
    }

    // A fixture window changed in memory (the actions under a fixture).
    function editFixed(id: string, change: var): void {
        fixedWindowList = fixedWindowList.map(w => w.id === id ? Object.assign({}, w, change) : w);
        windowsRevision++;
    }

    // A window the compositor knows, with an id it would accept.
    function known(id: string): var {
        const w = windowAt(id);
        if (!w)
            return null;
        return fixedWindows || (backend?.validId(id) ?? false) ? w : null;
    }

    function note(kind: string, id: string, ws: int): string {
        lastWindowAction = { kind: kind, id: id, address: id, workspace: ws };
        return "ok";
    }

    // Before acting on a window that isn't focused, a backend that only acts on the focused one
    // gets it focused first.
    function prepare(w: var): void {
        if (!capabilities.actsOnAnyWindow && !w.focused)
            backend?.focusWindow(w.id);
    }

    // Go to the window: its workspace, and the focus. Returns "ok" or "error: …".
    function focusWindow(id: string): string {
        const w = known(id);
        if (!w)
            return `error: unknown window ${id}`;
        if (fixedWindows) {
            let order = 1;
            fixedWindowList = fixedWindowList.map(x => Object.assign({}, x, {
                focused: x.id === id, focusOrder: x.id === id ? 0 : order++
            }));
            windowsRevision++;
        } else {
            backend.focusWindow(id);
        }
        return note("focus", id, w.workspace);
    }

    // Move the window to workspace `index` (1–10) of its monitor without following it.
    function moveWindow(id: string, index: int): string {
        const w = known(id);
        if (!w)
            return `error: unknown window ${id}`;
        if (!capabilities.canMoveToWorkspace)
            return "error: unsupported";
        if (!(Number.isInteger(index) && index >= 1 && index <= 10)) {
            console.warn(`compositor: workspace ${index} is not 1–10, nothing sent`);
            return `error: workspace ${index} is not 1–10`;
        }
        if (fixedWindows) {
            editFixed(id, { workspace: index, workspaceKey: String(index), workspaceName: String(index) });
        } else {
            const ws = (backend.workspaces ?? []).find(x => x.index === index && (x.monitor === w.monitor || x.monitor === ""));
            prepare(w);
            backend.moveWindow(id, ws ? ws.key : String(index));
        }
        return note("move", id, index);
    }

    function toggleFloating(id: string): string {
        const w = known(id);
        if (!w)
            return `error: unknown window ${id}`;
        if (!capabilities.canFloat)
            return "error: unsupported";
        if (fixedWindows) {
            editFixed(id, { floating: !w.floating });
        } else {
            prepare(w);
            backend.toggleFloating(id);
        }
        return note("float", id, w.workspace);
    }

    // Ask the window to close (the app may ask first). Under a fixture it is gone at once.
    function closeWindow(id: string): string {
        const w = known(id);
        if (!w)
            return `error: unknown window ${id}`;
        if (fixedWindows) {
            fixedWindowList = fixedWindowList.filter(x => x.id !== id);
            windowsRevision++;
        } else {
            prepare(w);
            backend.closeWindow(id);
        }
        return note("close", id, w.workspace);
    }
    // --- end spec 007 ------------------------------------------------------------------------------

    onFixedWorkspacesChanged: fixedFocus = 0
    onFixedFocusChanged: bump()

    Connections {
        target: Fixtures
        function onDataChanged() {
            root.fixedFocus = 0;
            root.bump();
            root.resetWindowsFixture();
        }
    }
}
