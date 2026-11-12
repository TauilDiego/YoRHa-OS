pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// spec 017 (contracts/servicos.md, data-model.md, research R5, R7, B6, B7, B15): idle time.
// Four limits from SYSTEM › Power: the warning (Lock after minus the warning's lead), lock, screen off and
// suspend. Each is an IdleMonitor (Quickshell's ext-idle-notify, respectInhibitors: the Wayland requests
// to stay on hold it) inside a Loader, made again on every change (B6: changing one while it runs breaks
// it). What holds all four: logind's `idle` inhibitors in block mode (the monitor doesn't see those, so
// they come from logind's list, re-read when logind says the list changed), hypridle or swayidle running
// (FR-054: the product counts nothing then, and the three rows say why), and any fixture (nothing is
// counted or done under one). D-Bus org.freedesktop.ScreenSaver requests are out of 0.1.0 (Q3).
//   warn    10 s before the lock, with the screen on: the veil and "Locking in N s." (IdleVeil, FR-033)
//   lock    Lock.lock("idle"), the cut (FR-005)
//   off     the screens off through the adapter; when the lock is due at the same time or before, the
//           lock first (FR-034); any key or motion turns them on (Hyprland's own options, R7, and here)
//   suspend Logind.suspend(); Lock before suspend locks on the way (Logind, FR-037)
// With the session locked the warning and the lock rest; screen off and suspend keep their time (FR-034).
// YORHA_IDLE_SCALE (environment only, never in the catalog, FR-072) divides every limit, for the lab; the
// warning's lead stays 10 s (at most half the lock's time), so the countdown reads the same.
// Never sleep (amendment of 12.11, FR-080, FR-082): while it is on there is no suspend limit (the saved Suspend
// after stays as it was), and the screens Lid keeps off under a closed lid (keepOff) are never turned on here.
Singleton {
    id: root

    readonly property bool fixed: Fixtures.has("idle")
    readonly property var fixture: (fixed ? Fixtures.get("idle") : null) ?? {}     // never null (see Lock.fixture)

    readonly property real scale: {
        const v = Number(Quickshell.env("YORHA_IDLE_SCALE") || 1);
        return isFinite(v) && v >= 1 ? v : 1;
    }
    // "5m" → 300 s; "never" → null
    function secondsOf(id: string): var {
        const m = /^([0-9]+)m$/.exec(String(id));
        return m ? Number(m[1]) * 60 / scale : null;
    }
    // Never sleep is on: no suspend by idle time (FR-080).
    readonly property bool suspendOverridden: Settings.powerNeverSleep
    // { warn, lock, off, suspend } in seconds (null = never).
    readonly property var limits: {
        const lock = secondsOf(Settings.powerLockAfter);
        return {
            warn: lock === null ? null : lock - Math.min(10, lock / 2),
            lock: lock,
            off: secondsOf(Settings.powerScreenOff),
            suspend: suspendOverridden ? null : secondsOf(Settings.powerSuspendAfter)
        };
    }
    // The warning's length, in s.
    readonly property real lead: limits.lock === null ? 0 : limits.lock - limits.warn

    // "hypridle", "swayidle" or "": another tool already counts idle time (FR-054).
    readonly property string toolRunning: fixed ? (["hypridle", "swayidle"].includes(fixture.tool) ? fixture.tool : "") : liveTool
    property string liveTool: ""
    // Who asks the screen to stay on: logind's idle inhibitors and the other tool. (The Wayland requests
    // hold the monitors themselves; nobody can list them.)
    readonly property var heldBy: fixed ? (Array.isArray(fixture.heldBy) ? fixture.heldBy : []) : liveHeldBy
    readonly property var liveHeldBy: {
        const out = Session.idleInhibitors.map(i => ({ who: String(i.who), why: String(i.why), kind: "logind" }));
        if (liveTool !== "")
            out.push({ who: liveTool, why: "", kind: "tool" });
        return out;
    }
    readonly property bool held: fixed ? (fixture.held === true || toolRunning !== "") : liveHeldBy.length > 0
    // The warning before the lock (FR-033) and the seconds left on it.
    property bool liveWarning: false
    property double warnEndsAt: 0
    property int liveWarnLeft: 0
    readonly property int warnLeft: fixed ? Number(fixture.warnLeft ?? 0) : (liveWarning ? liveWarnLeft : 0)
    readonly property bool warning: fixed ? warnLeft > 0 : liveWarning
    // The screens the shell turned off (it turns them on at the next motion, and when it starts, FR-035).
    property var screenOffByUs: []
    // The screens Lid keeps off under a closed lid with Never sleep on (FR-082, FR-044): never turned on here.
    property var keptOff: []
    function keepOff(name: string): void {
        if (name !== "" && !keptOff.includes(name))
            keptOff = keptOff.concat([name]);
    }
    function releaseOff(): void {
        keptOff = [];
    }
    // Lid's guard: a key or motion while a screen is kept off (Hyprland may have turned it on).
    signal motion()
    // Goes up each time the monitors are made again (B6).
    property int generation: 0

    readonly property bool canLock: Compositor.supports("sessionLock")
    readonly property bool canScreenPower: Compositor.supports("screenPower")
    // Counting at all: no fixture, nobody holding it.
    readonly property bool counting: !Fixtures.active && !held
    // Made false for a moment by rebuild(): every Loader lets its monitor go, then makes a new one.
    property bool alive: true
    readonly property bool wantWarn: alive && counting && canLock && limits.warn !== null && !Lock.covering
    readonly property bool wantLock: alive && counting && canLock && limits.lock !== null && !Lock.covering
    readonly property bool wantOff: alive && counting && canScreenPower && limits.off !== null
    readonly property bool wantSuspend: alive && counting && limits.suspend !== null

    // Every change asks for this (a row, someone holding it or letting go).
    function rebuild(): void {
        generation++;
        alive = false;
        aliveAgain.restart();
    }
    Timer {
        id: aliveAgain
        interval: 0
        onTriggered: root.alive = true
    }
    onLimitsChanged: rebuild()
    onHeldChanged: {
        console.info(`idle: ${held ? "held by " + JSON.stringify(heldBy) : "nobody holds it now"}`);
        rebuild();
    }

    // The last actions, for the tests: [{ what, at (epoch ms) }].
    property var events: []
    function record(what: string): void {
        const now = Date.now();
        events = events.concat([{ what: what, at: now }]).slice(-20);
        console.info(`idle: ${what} at ${now}`);
    }

    // --- the four monitors (B6) ---------------------------------------------------------------------
    component Limit: Loader {
        id: slot
        required property string what
        required property var seconds
        sourceComponent: IdleMonitor {
            timeout: Number(slot.seconds)
            respectInhibitors: true
            onIsIdleChanged: root.changed(slot.what, isIdle)
        }
    }
    Limit { what: "warn"; seconds: root.limits.warn; active: root.wantWarn }
    Limit { what: "lock"; seconds: root.limits.lock; active: root.wantLock }
    Limit { what: "off"; seconds: root.limits.off; active: root.wantOff }
    Limit { what: "suspend"; seconds: root.limits.suspend; active: root.wantSuspend }

    function changed(what: string, idle: bool): void {
        if (!idle) {
            resumed();
            return;
        }
        switch (what) {
        case "warn":
            if (Lock.covering)
                return;
            if (screensOff()) {
                record("warn skipped (screen off)");
                return;
            }
            startWarning();
            return;
        case "lock":
            stopWarning("lock");
            record("lock");
            Lock.lock("idle");
            return;
        case "off":
            // FR-034: when the lock is due too, it comes first; the screens go off once it is confirmed.
            if (canLock && limits.lock !== null && limits.lock <= limits.off && !(Lock.locked && Lock.confirmed)) {
                record("off after the lock");
                Lock.lock("idle");
                pendingOff = true;
                offAfterLockTimer.restart();
                return;
            }
            turnOff();
            return;
        case "suspend":
            record("suspend");
            Logind.suspend();
            return;
        }
    }
    // Any key or motion: the warning goes, the screens the shell turned off come back.
    function resumed(): void {
        motion();
        pendingOff = false;
        offAfterLockTimer.stop();
        if (liveWarning)
            stopWarning("motion");
        if (screenOffByUs.length > 0)
            turnOn("motion");
    }

    // --- the warning (FR-033) ------------------------------------------------------------------------
    function startWarning(): void {
        if (liveWarning)
            return;
        warnEndsAt = Date.now() + lead * 1000;
        liveWarnLeft = Math.ceil(lead);
        liveWarning = true;
        record(`warn (${liveWarnLeft} s)`);
        warnTick.start();
    }
    function stopWarning(why: string): void {
        if (!liveWarning)
            return;
        warnTick.stop();
        liveWarning = false;
        if (why !== "lock")
            record(`warn cancelled (${why})`);
    }
    Timer {
        id: warnTick
        interval: 200
        repeat: true
        onTriggered: root.liveWarnLeft = Math.max(0, Math.ceil((root.warnEndsAt - Date.now()) / 1000))
    }
    Connections {
        target: Lock
        function onCoveringChanged(): void {
            if (Lock.covering)
                root.stopWarning("lock");
        }
        function onLockConfirmed(): void {
            if (root.pendingOff) {
                offAfterLockTimer.stop();
                root.turnOff();
            }
        }
    }

    // --- the screens (FR-035, R7) --------------------------------------------------------------------
    property bool pendingOff: false
    Timer {
        id: offAfterLockTimer
        interval: 1500
        onTriggered: if (root.pendingOff) root.turnOff()
    }
    function screensOff(): bool {
        if (screenOffByUs.length > 0)
            return true;
        const st = Compositor.screenPowerStates;
        const names = Object.keys(st);
        return names.length > 0 && names.every(n => st[n] === false);
    }
    function turnOff(): void {
        pendingOff = false;
        const st = Compositor.screenPowerStates;
        let names = Object.keys(st).filter(n => st[n] !== false);
        if (names.length === 0)
            for (const s of Quickshell.screens)
                names.push(String(s.name));
        const r = Compositor.setScreenPower(false, []);
        record(`off ${JSON.stringify(names)}: ${r}`);
        if (r === "ok") {
            screenOffByUs = names;
            saveOff();
        }
    }
    function turnOn(why: string): void {
        const names = screenOffByUs.filter(n => !keptOff.includes(n));
        if (names.length === 0) {                // an empty list would mean every screen
            screenOffByUs = [];
            saveOff();
            return;
        }
        const r = Compositor.setScreenPower(true, names);
        record(`on ${JSON.stringify(names)} (${why}): ${r}`);
        screenOffByUs = [];
        saveOff();
    }
    // After a wake (FR-075, 11.11 on the owner's notebook: the screen this shell turned off before the idle suspend
    // stayed off after the wake, with the session locked): every screen off, ours or not, comes back on at once, and
    // the monitors start over (the idle time counts from the wake). Returns the screens it asked on.
    property double litAtWake: 0
    function lightAll(why: string): var {
        const st = Compositor.screenPowerStates;
        const off = Object.keys(st).filter(n => st[n] === false);
        const names = screenOffByUs.concat(off.filter(n => !screenOffByUs.includes(n))).filter(n => !keptOff.includes(n));
        pendingOff = false;
        offAfterLockTimer.stop();
        if (names.length === 0)
            return [];
        const r = Compositor.setScreenPower(true, names);
        record(`on ${JSON.stringify(names)} (${why}): ${r}`);
        screenOffByUs = [];
        saveOff();
        return names;
    }
    Connections {
        target: Logind
        function onPrepareForSleep(start: bool): void {
            if (start || Fixtures.active)
                return;
            if (root.lightAll("wake").length > 0)
                root.litAtWake = Date.now();
            root.rebuild();
        }
    }
    // Kept in $XDG_RUNTIME_DIR, so a shell that starts again turns on what the last one turned off.
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/yorha-shell"
    FileView {
        id: offFile
        path: root.runDir + "/screen-off"
        printErrors: false
        blockLoading: true
    }
    function saveOff(): void {
        offWrite.command = ["sh", "-c", 'mkdir -p "$1" && if [ -n "$2" ]; then printf "%s\\n" "$2" > "$1/screen-off"; else rm -f "$1/screen-off"; fi',
                            "sh", runDir, screenOffByUs.join(" ")];
        offWrite.running = true;
    }
    Process {
        id: offWrite
    }
    Timer {
        id: onAtStart
        interval: 500
        onTriggered: {
            const names = offFile.loaded ? String(offFile.text()).trim().split(/\s+/).filter(n => /^[A-Za-z0-9_.-]+$/.test(n)) : [];
            if (names.length === 0)
                return;
            root.screenOffByUs = names;
            root.turnOn("start");
        }
    }

    // --- who holds it --------------------------------------------------------------------------------
    // hypridle or swayidle (B15: the process; hypridle also shows in logind's list as who=hypridle).
    Process {
        id: toolQuery
        command: ["pgrep", "-x", "-l", "hypridle|swayidle"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = String(text).split("\n").map(l => l.trim().split(/\s+/)[1] ?? "").filter(n => n !== "");
                const fromList = Session.inhibitors.some(i => i.who === "hypridle") ? "hypridle" : "";
                const tool = found.includes("hypridle") ? "hypridle" : found.includes("swayidle") ? "swayidle" : fromList;
                if (tool !== root.liveTool) {
                    console.info(`idle: ${tool === "" ? "no other idle tool now" : tool + " is running: the product counts nothing (FR-054)"}`);
                    root.liveTool = tool;
                }
            }
        }
    }
    Timer {
        id: toolPoll
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!toolQuery.running) toolQuery.running = true
    }
    Connections {
        target: Logind
        function onInhibitorsChanged(): void {
            Session.refreshInhibitors();
        }
    }

    function start(): void {
        if (Fixtures.active) {
            toolPoll.stop();
            return;
        }
        toolPoll.start();
        Session.refreshInhibitors();
        onAtStart.restart();
    }
    Component.onCompleted: start()
    Connections {
        target: Fixtures
        function onActiveChanged(): void {
            root.stopWarning("fixture");
            root.start();
        }
    }

    function dump(): var {
        return {
            limits: limits,
            lead: lead,
            scale: scale,
            counting: counting,
            monitors: { warn: wantWarn, lock: wantLock, off: wantOff, suspend: wantSuspend },
            held: held,
            heldBy: heldBy,
            warning: warning,
            warnLeft: warnLeft,
            screenOffByUs: screenOffByUs,
            keptOff: keptOff,
            suspendOverridden: suspendOverridden,
            toolRunning: toolRunning,
            generation: generation,
            events: events,
            fixture: fixed
        };
    }
}
