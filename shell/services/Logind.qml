pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// spec 017 (contracts/servicos.md, research R3, B3, B11, B12): the shell and logind.
// - Listens with one `gdbus monitor --system --dest org.freedesktop.login1`: this session's Lock and
//   Unlock (→ Lock.lock("logind") / Lock.unlockedBySystem()), the manager's PrepareForSleep, and the
//   manager's PropertiesChanged (LidClosed, Docked; Block/DelayInhibited, so Idle re-reads who holds it).
// - Delays the sleep, never blocks it (FR-037): a `systemd-inhibit --what=sleep --mode=delay` child, alive
//   while Lock before suspend is on and the session is open. On PrepareForSleep(true) it asks the lock
//   (source "sleep") and lets go when the compositor confirms it (Lock.lockConfirmed), at once when the
//   session is already locked (FR-039) or held by another locker (FR-056), and on its own just before
//   logind's own deadline (InhibitDelayMaxUSec, 5 s on Arch) if the lock never confirms: the machine
//   sleeps anyway, and the log says so. The child is `cat` on a pipe from the shell, so it ends with the
//   shell even on a kill -9 (no orphan holding every later sleep).
// - Never sleep (amendment of 12.11, FR-081, FR-086, FR-087): while it is on, a second child holds logind's
//   lid handling, `systemd-inhibit --what=handle-lid-switch --mode=block`, the same way (cat on a pipe, and
//   setpriv's death signal), so closing the lid never suspends and Lid locks instead. It is the product's only
//   `block`, and never `sleep`: POWER › Suspend, `systemctl suspend` and UPower's critical battery action still
//   put the machine to sleep. Taken first thing at start; asked again 1 s after it ends on its own; a refusal at
//   birth (polkit) is kept in lidHoldRefused and not retried until the row is turned off and on again.
//   Only on AC power (FR-090, Battery.onAC): on battery nothing is held, so the lid suspends as the system says.
// - Tells Lock about the sleep and the wake (Lock.sleepStarting(), Lock.woke()): its wake guard and the
//   watch over the lock surfaces' frames (FR-075 to FR-077).
// - The machine slept with the shell down (FR-040, B3b): /sys/power/suspend_stats/success is kept in
//   $XDG_RUNTIME_DIR/yorha-shell/sleep.count; at start, a bigger number, no lock marker of Lock's own
//   (Lock restores those itself, and only when the compositor allows it) and Lock before suspend → lock.
// - Reads the lid's properties (B12) with busctl; front C uses them.
// Every program is called by argv (the one `sh -c` takes its values as arguments, never in its text).
// With a fixture nothing reaches logind.
Singleton {
    id: root

    // The object path of this session (sd-bus label escaping of XDG_SESSION_ID), or logind's "auto".
    readonly property string sessionId: String(Quickshell.env("XDG_SESSION_ID") ?? "")
    function escapeLabel(s: string): string {
        let out = "";
        for (let i = 0; i < s.length; i++) {
            const c = s[i];
            if (/[A-Za-z]/.test(c) || (i > 0 && /[0-9]/.test(c)))
                out += c;
            else
                out += "_" + ("0" + c.charCodeAt(0).toString(16)).slice(-2);
        }
        return out;
    }
    readonly property string sessionPath: "/org/freedesktop/login1/session/" + (sessionId === "" ? "auto" : escapeLabel(sessionId))
    // The real path the signals carry ("auto" resolved by GetSession at start).
    property string signalPath: sessionId === "" ? "" : sessionPath

    readonly property bool lidFixed: Fixtures.has("lid")
    readonly property var lidFixture: (lidFixed ? Fixtures.get("lid") : null) ?? {}     // never null (see Lock.fixture)

    // The lid's properties (B12); with the fixture, its values.
    readonly property bool lidClosed: lidFixed ? lidFixture.closed === true : liveLidClosed
    property bool liveLidClosed: false
    // The manager's properties came in once (until then LidClosed is only the default: open).
    property bool propsRead: false
    readonly property bool docked: lidFixed ? lidFixture.otherScreenOn === true : liveDocked
    property bool liveDocked: false
    // { lid, docked, external }: HandleLidSwitch, HandleLidSwitchDocked, HandleLidSwitchExternalPower
    readonly property var rule: lidFixed && lidFixture.rule ? lidFixture.rule : liveRule
    property var liveRule: ({ lid: "suspend", docked: "ignore", external: "suspend" })
    // logind's own deadline for a delay (InhibitDelayMaxUSec), in ms.
    property int delayMaxMs: 5000

    // /sys/power/suspend_stats/success: readable by everyone; a number that went up means the machine
    // slept (B3b). Read when the shell starts (start()) and by `cat` after every wake.
    property int sleepCount: 0
    function readSleepCount(): void {
        countRead("read");
    }

    // --- the sleep delay (FR-037, FR-039, FR-056) -------------------------------------------------------
    // Between PrepareForSleep(true) and (false).
    property bool sleeping: false
    // This sleep's lock never confirmed in time: the delay was let go anyway.
    property bool gaveUp: false
    readonly property bool lockBeforeSuspend: Settings.powerLockBeforeSuspend
    readonly property bool canLock: Compositor.supports("sessionLock")
    // The session is locked for sure: confirmed by the compositor, or another locker holds it.
    readonly property bool sessionSafe: (Lock.locked && Lock.confirmed) || Lock.state === "heldByOther"
    readonly property bool holdWanted: !Fixtures.active && lockBeforeSuspend && canLock && !sessionSafe && !gaveUp
    // The delay child is alive. Never `block`.
    readonly property bool holdingSleep: delay.running
    onHoldWantedChanged: syncHold()

    property bool letGo: false
    function syncHold(): void {
        if (holdWanted && !delay.running) {
            letGo = false;
            delay.running = true;
        } else if (!holdWanted && delay.running && !letGo) {
            letGo = true;
            delay.running = false;
            if (sleeping) {
                // The lock's confirmation reaches here first (sessionSafe follows Lock.confirmed, before
                // lockConfirmed is emitted): logged with the same instant, then the release.
                const now = Date.now();
                if (sessionSafe && Lock.state !== "heldByOther")
                    console.info(`logind: lock confirmed at ${now}, ${now - sleepAt} ms after PrepareForSleep`);
                console.info(`logind: sleep delay released at ${now}, ${now - sleepAt} ms after PrepareForSleep (${sessionSafe ? (Lock.state === "heldByOther" ? "another locker holds the session" : "lock confirmed") : "not locked"})`);
            }
        }
    }
    Process {
        id: delay
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=YoRHa-Shell", "--why=Locking the screen first", "cat"]
        stdinEnabled: true
        onRunningChanged: console.info(`logind: sleep delay ${running ? "held" : "let go"}`)
        onExited: code => {
            root.letGo = false;
            // Ended without being asked (logind restarted, a kill): hold again after a breath.
            if (root.holdWanted)
                holdAgain.restart();
        }
    }
    Timer {
        id: holdAgain
        interval: 1000
        onTriggered: root.syncHold()
    }

    // --- the lid hold (Never sleep, FR-081) --------------------------------------------------------------
    // Only on AC power (FR-090): on battery the lid follows the system's rule, and going on battery lets it go.
    readonly property bool lidHoldWanted: !Fixtures.active && Settings.powerNeverSleep && Battery.onAC
    readonly property bool holdingLid: lidHold.running
    // logind's refusal (polkit), or "": not asked again until the mode goes off.
    property string lidHoldRefused: ""
    property double lidHoldAt: 0
    property bool lidLetGo: false
    onLidHoldWantedChanged: {
        if (!lidHoldWanted)
            lidHoldRefused = "";
        syncLidHold();
    }
    function syncLidHold(): void {
        if (lidHoldWanted && !lidHold.running && lidHoldRefused === "") {
            lidLetGo = false;
            lidHoldAt = Date.now();
            lidHold.running = true;
        } else if (!lidHoldWanted && lidHold.running) {
            lidLetGo = true;
            lidHold.running = false;
        }
    }
    Process {
        id: lidHold
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=YoRHa-Shell",
                  "--why=Never sleep is on: closing the lid locks", "cat"]
        stdinEnabled: true
        stderr: StdioCollector {
            id: lidHoldErr
        }
        onRunningChanged: console.info(`logind: lid hold (Never sleep) ${running ? "held" : "let go"}`)
        onExited: code => {
            const asked = root.lidLetGo;
            root.lidLetGo = false;
            if (asked || !root.lidHoldWanted)
                return;
            // Ended at birth with an error: logind (polkit) said no. Kept, not retried in a loop.
            if (code !== 0 && Date.now() - root.lidHoldAt < 1500) {
                root.lidHoldRefused = String(lidHoldErr.text).trim() || `systemd-inhibit exited ${code}`;
                console.info(`logind: the lid hold was refused: ${root.lidHoldRefused}`);
                return;
            }
            console.info(`logind: the lid hold ended on its own (${code}); holding it again`);
            lidHoldAgain.restart();
        }
    }
    Timer {
        id: lidHoldAgain
        interval: 1000
        onTriggered: root.syncLidHold()
    }

    property double sleepAt: 0
    function handleSleep(start: bool): void {
        prepareForSleep(start);
        if (start) {
            sleeping = true;
            sleepAt = Date.now();
            console.info(`logind: PrepareForSleep(true) at ${sleepAt}`);
            if (!lockBeforeSuspend || !canLock) {
                console.info(`logind: PrepareForSleep(true); Lock before suspend ${lockBeforeSuspend ? "on, but the compositor can't lock" : "off"}: not locking`);
                Lock.sleepStarting();      // a session locked already still gets its wake guard
                return;
            }
            if (sessionSafe) {
                console.info(`logind: PrepareForSleep(true); already ${Lock.state === "heldByOther" ? "held by another locker" : "locked"}: nothing to wait for`);
                Lock.sleepStarting();
                syncHold();
                return;
            }
            console.info("logind: PrepareForSleep(true); locking before the sleep");
            Lock.lock("sleep");
            Lock.sleepStarting();
            giveUpTimer.interval = Math.max(1000, delayMaxMs - 500);
            giveUpTimer.restart();
            syncHold();
        } else {
            console.info(`logind: PrepareForSleep(false), awake after ${sleepAt > 0 ? Date.now() - sleepAt : 0} ms`);
            giveUpTimer.stop();
            sleeping = false;
            gaveUp = false;
            countRead("wake");
            // FR-089: the lid's state read again after every wake (a change while asleep reaches the monitor late, if at all).
            if (!propsQuery.running)
                propsQuery.running = true;
            syncHold();
            // The lock's wake watch (its surfaces' frames, the guard, the key hint).
            Lock.woke();
        }
    }
    Timer {
        id: giveUpTimer
        onTriggered: {
            if (!root.sleeping || root.sessionSafe)
                return;
            console.info(`logind: the lock didn't confirm in ${interval} ms (state ${Lock.state}); letting the machine sleep anyway (FR-037)`);
            root.gaveUp = true;
            root.syncHold();
        }
    }
    Connections {
        target: Lock
        function onLockConfirmed(): void {
            root.syncHold();
        }
    }

    // --- the monitor (B3) -----------------------------------------------------------------------------
    signal prepareForSleep(bool start)
    signal lockRequested()
    signal unlockRequested()
    // logind's inhibitor list changed (Block/DelayInhibited): Idle re-reads who holds idle time.
    signal inhibitorsChanged()

    function onMonitorLine(line: string): void {
        const m = /^(\S+): (\S+) \((.*)\)\s*$/.exec(line);
        if (!m)
            return;
        const path = m[1], member = m[2], args = m[3];
        if (member === "org.freedesktop.login1.Manager.PrepareForSleep") {
            handleSleep(/^true/.test(args));
            return;
        }
        if (path === signalPath && member === "org.freedesktop.login1.Session.Lock") {
            console.info("logind: Lock asked for this session");
            lockRequested();
            Lock.lock("logind");
            return;
        }
        if (path === signalPath && member === "org.freedesktop.login1.Session.Unlock") {
            console.info("logind: Unlock asked for this session");
            unlockRequested();
            Lock.unlockedBySystem();
            return;
        }
        if (member !== "org.freedesktop.DBus.Properties.PropertiesChanged")
            return;
        if (path === "/org/freedesktop/login1") {
            const lid = /'LidClosed': <(true|false)>/.exec(args);
            if (lid)
                liveLidClosed = lid[1] === "true";
            const dock = /'Docked': <(true|false)>/.exec(args);
            if (dock)
                liveDocked = dock[1] === "true";
            if (/'(Block|Delay)Inhibited'/.test(args))
                inhibitorsChanged();
        } else if (path === signalPath) {
            const hint = /'LockedHint': <(true|false)>/.exec(args);
            if (hint)
                lockedHint = hint[1] === "true";
        }
    }
    Process {
        id: monitor
        // setpriv (util-linux) ends it with the shell, even on a kill -9: no orphan monitors.
        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        environment: Product.plainEnv
        stdout: SplitParser {
            onRead: line => root.onMonitorLine(line)
        }
        onExited: code => {
            if (!Fixtures.active) {
                console.info(`logind: gdbus monitor ended (${code}); starting it again`);
                monitorAgain.restart();
            }
        }
    }
    Timer {
        id: monitorAgain
        interval: 2000
        onTriggered: {
            if (!Fixtures.active && !monitor.running) {
                monitor.running = true;
                // what changed while no monitor ran (LidClosed above all, FR-089)
                if (!propsQuery.running)
                    propsQuery.running = true;
            }
        }
    }

    // "auto" (no XDG_SESSION_ID) resolved to the session's real path, for the signals.
    Process {
        id: sessionQuery
        command: ["busctl", "--system", "--json=short", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
                  "org.freedesktop.login1.Manager", "GetSession", "s", "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.signalPath = String(JSON.parse(text).data[0]);
                } catch (e) {
                    console.info(`logind: GetSession auto unreadable: ${text.trim()}`);
                }
            }
        }
    }

    // The manager's properties (B12), at start; LidClosed and Docked follow the monitor afterwards.
    readonly property var managerProps: ["LidClosed", "Docked", "HandleLidSwitch", "HandleLidSwitchDocked", "HandleLidSwitchExternalPower", "InhibitDelayMaxUSec"]
    Process {
        id: propsQuery
        command: ["busctl", "--system", "--json=short", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1",
                  "org.freedesktop.login1.Manager"].concat(root.managerProps)
        stdout: StdioCollector {
            onStreamFinished: root.parseProps(text)
        }
    }
    function parseProps(text: string): void {
        const lines = String(text).split("\n").filter(l => l.trim() !== "");
        if (lines.length !== managerProps.length) {
            console.info(`logind: manager properties unreadable: ${text.trim().slice(0, 200)}`);
            return;
        }
        try {
            const v = lines.map(l => JSON.parse(l).data);
            liveLidClosed = v[0] === true;
            propsRead = true;
            liveDocked = v[1] === true;
            liveRule = { lid: String(v[2]), docked: String(v[3]), external: String(v[4]) };
            const us = Number(v[5]);
            if (isFinite(us) && us > 0)
                delayMaxMs = Math.round(us / 1000);
        } catch (e) {
            console.info(`logind: manager properties unreadable: ${e}`);
        }
    }

    // --- LockedHint (FR-003): the shell keeps it equal to the real state. B3: Hyprland doesn't touch it.
    property bool lockedHint: false
    Process {
        id: hintQuery
        command: ["busctl", "--system", "--json=short", "get-property", "org.freedesktop.login1", root.sessionPath,
                  "org.freedesktop.login1.Session", "LockedHint"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.lockedHint = JSON.parse(text).data === true;
                } catch (e) {
                    console.info(`logind: LockedHint unreadable: ${text.trim()}`);
                }
            }
        }
    }
    function readLockedHint(): void {
        if (!Fixtures.active && !hintQuery.running)
            hintQuery.running = true;
    }
    function setLockedHint(on: bool): void {
        if (Fixtures.active)
            return;
        hintWrite.command = ["busctl", "--system", "call", "org.freedesktop.login1", sessionPath,
                             "org.freedesktop.login1.Session", "SetLockedHint", "b", on ? "true" : "false"];
        hintWrite.asked = on;
        hintWrite.running = true;
    }
    Process {
        id: hintWrite
        property bool asked: false
        stderr: StdioCollector {
            id: hintErr
        }
        onExited: code => {
            if (code === 0)
                root.lockedHint = asked;
            else
                console.info(`logind: SetLockedHint ${asked} failed (${code}): ${hintErr.text.trim()}`);
        }
    }

    // Ask logind to suspend (it respects the other programs' inhibitors, FR-036). Never with a fixture.
    function suspend(): void {
        if (Fixtures.active) {
            console.info("logind: suspend asked under a fixture: nothing happens");
            return;
        }
        console.info("logind: systemctl suspend");
        suspendProc.running = true;
    }
    Process {
        id: suspendProc
        command: ["systemctl", "suspend"]
        stderr: StdioCollector {
            id: suspendErr
        }
        onExited: code => {
            if (code !== 0)
                console.info(`logind: systemctl suspend exited with ${code}: ${suspendErr.text.trim()}`);
        }
    }

    // --- the sleep that happened with the shell down (FR-040, B3b) -------------------------------------
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/yorha-shell"
    // The count this shell last saw, from $runDir/sleep.count (-1: no file yet).
    property int savedSleepCount: -1
    // One `cat` for the three: the kernel's count, the last one seen, and whether Lock's marker says locked
    // (data-model.md: `locked=1` while the shell holds the lock). `why`: start, wake or read.
    function countRead(why: string): void {
        if (Fixtures.active)
            return;
        if (countQuery.running) {
            countQuery.again = why === "start" ? "start" : (countQuery.again || why);
            return;
        }
        countQuery.why = why;
        countQuery.running = true;
    }
    Process {
        id: countQuery
        property string why: ""
        property string again: ""
        command: ["sh", "-c", 'cat /sys/power/suspend_stats/success 2>/dev/null || echo 0; cat "$1/sleep.count" 2>/dev/null || echo -1; '
                  + 'grep -qx "locked=1" "$1/lock.state" 2>/dev/null && echo 1 || echo 0', "sh", root.runDir]
        stdout: StdioCollector {
            onStreamFinished: root.countsRead(countQuery.why, text)
        }
        onExited: {
            if (again !== "") {
                const w = again;
                again = "";
                root.countRead(w);
            }
        }
    }
    function countsRead(why: string, text: string): void {
        const v = String(text).trim().split("\n").map(l => Number(l.trim()));
        if (v.length < 3 || !v.every(n => isFinite(n))) {
            console.info(`logind: suspend counts unreadable: ${String(text).trim()}`);
            return;
        }
        sleepCount = v[0];
        if (why !== "start") {
            if (why === "wake")
                writeSleepCount();
            return;
        }
        savedSleepCount = v[1];
        const marker = v[2] === 1;
        console.info(`logind: suspend_stats/success ${sleepCount}, last seen ${savedSleepCount}`);
        if (savedSleepCount >= 0 && sleepCount > savedSleepCount) {
            if (marker)
                console.info(`logind: the machine slept with the shell down (${savedSleepCount} → ${sleepCount}); Lock's marker is there, Lock restores it`);
            else if (!lockBeforeSuspend)
                console.info(`logind: the machine slept with the shell down (${savedSleepCount} → ${sleepCount}); Lock before suspend off`);
            else {
                // Lock itself does nothing where the compositor can't lock.
                console.info(`logind: the machine slept with the shell down (${savedSleepCount} → ${sleepCount}); locking now (FR-040)`);
                Lock.lock("sleep");
            }
        }
        writeSleepCount();
    }
    FileView {
        id: startSys
        path: "/sys/power/suspend_stats/success"
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: startLast
        path: root.runDir + "/sleep.count"
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: startMarker
        path: root.runDir + "/lock.state"
        blockLoading: true
        printErrors: false
    }
    function writeSleepCount(): void {
        if (Fixtures.active)
            return;
        countWrite.command = ["sh", "-c", 'mkdir -p "$1" && cat /sys/power/suspend_stats/success > "$1/sleep.count.tmp" && mv "$1/sleep.count.tmp" "$1/sleep.count"',
                              "sh", runDir];
        countWrite.running = true;
    }
    Process {
        id: countWrite
    }

    function start(): void {
        if (Fixtures.active)
            return;
        syncLidHold();                           // first thing (FR-087)
        if (sessionId === "")
            sessionQuery.running = true;
        monitor.running = true;
        propsQuery.running = true;
        readLockedHint();
        // Right away, from the files alone: with Lock's marker there, Lock restores (and only it knows whether
        // the compositor allows that); without one, no dead lock is held, so asking is safe. Read synchronously
        // while the shell is being built (blockLoading: text() waits for the file); `cat` if that gave nothing.
        const cur = String(startSys.text()).trim();
        if (/^[0-9]+$/.test(cur)) {
            const last = String(startLast.text()).trim();
            const locked = /(^|\n)locked=1(\n|$)/.test(String(startMarker.text()));
            countsRead("start", `${cur}\n${/^[0-9]+$/.test(last) ? last : -1}\n${locked ? 1 : 0}`);
        } else {
            countRead("start");
        }
        syncHold();
    }
    function stop(): void {
        monitorAgain.stop();
        holdAgain.stop();
        lidHoldAgain.stop();
        giveUpTimer.stop();
        monitor.running = false;
        delay.running = false;
        if (lidHold.running) {
            lidLetGo = true;
            lidHold.running = false;
        }
    }
    Component.onCompleted: start()
    Connections {
        target: Fixtures
        function onActiveChanged(): void {
            if (Fixtures.active)
                root.stop();
            else
                root.start();
        }
    }

    function dump(): var {
        return {
            sessionPath: sessionPath,
            signalPath: signalPath,
            lidClosed: lidClosed,
            docked: docked,
            rule: rule,
            sleepCount: sleepCount,
            savedSleepCount: savedSleepCount,
            holdingSleep: holdingSleep,
            neverSleep: { on: Settings.powerNeverSleep, holding: holdingLid, refused: lidHoldRefused, onAC: Battery.onAC },
            holdWanted: holdWanted,
            sleeping: sleeping,
            gaveUp: gaveUp,
            delayMaxMs: delayMaxMs,
            monitoring: monitor.running,
            lockedHint: lockedHint
        };
    }
}
