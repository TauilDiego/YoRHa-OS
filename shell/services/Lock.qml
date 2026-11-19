pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import "../ds"
import "../strings"

// spec 017 (contracts/servicos.md, data-model.md): the session lock's state.
//   - lock(source) checks for another locker first (R6: a known locker process, or LockedHint set
//     without us); found: heldByOther, nothing on screen, a log line. Otherwise the marker
//     ($XDG_RUNTIME_DIR/yorha-shell/lock.state, written with mv at the request, B2/B3b) and the lock:
//     the menu's source enters with the pause menu's triangles over the desktop (LockScreen's
//     overlay), every other one with the cut (FR-005).
//   - The compositor's `secure` makes it confirmed, sets LockedHint (FR-003) and emits lockConfirmed.
//   - The password (R4, B5): one PamContext on the system's "login" service. The text lives only in
//     `secret`, given once to PAM and zeroed (FR-015); an empty field never reaches PAM (FR-016).
//     Locked out: faillock --user + /etc/security/faillock.conf (deny, unlock_time, fail_interval).
//   - The way back after a crash (FR-020, B2): at start, a marker and the compositor's restore option
//     on lock again with the cut; a marker with the option off doesn't ask anything (the shell would
//     die in a loop): restoreBlocked, one log line, and the way out is the TTY (FR-021).
//   - Nothing unlocks without the password but logind's Unlock with the shell up (Q2, FR-021).
// With any fixture nothing locks, unlocks, calls PAM, turns a screen off or suspends (FR-071): the
// "lock" fixture drives every field, and the lock screen shows it in preview windows.
Singleton {
    id: root

    // --- the state (data-model.md) -------------------------------------------------------------------
    readonly property var states: ["open", "requested", "entering", "locked", "leaving", "heldByOther"]
    readonly property var sources: ["menu", "logind", "idle", "sleep", "lid", "restore"]
    readonly property var cards: ["ready", "typing", "checking", "failed", "lockedOut"]

    // The "lock" fixture (US10): { state, card, length, capsLock, lockoutLeft, cardScreen, source, other,
    // clock, user }. `lock fixture <state>` changes its state in memory.
    readonly property bool preview: Fixtures.has("lock")
    // Never null: a fixture loaded at run time can flip `preview` before this binding follows (a TypeError in the log).
    readonly property var fixture: (preview ? Fixtures.get("lock") : null) ?? {}
    property string fixtureState: ""
    property int fixtureLength: -1
    // The real lock: no fixture at all, and a compositor that can (sessionLock).
    readonly property bool real: !Fixtures.active && Compositor.supports("sessionLock")

    property string liveState: "open"
    property string liveSource: ""
    property string liveLockedAt: ""
    property string liveCardScreen: ""
    property string liveCard: "ready"
    property int liveLength: 0
    property string liveOther: ""
    property bool liveCaps: false
    property int liveLockoutLeft: 0

    readonly property string state: preview ? (fixtureState !== "" ? fixtureState : (states.includes(fixture.state) ? fixture.state : "locked")) : liveState
    readonly property bool confirmed: preview ? state === "locked" : surfaceSecure
    readonly property string source: preview ? String(fixture.source ?? "menu") : liveSource
    readonly property string lockedAt: preview ? String(fixture.clock ?? "") : liveLockedAt
    readonly property string cardScreen: preview ? String(fixture.cardScreen ?? (Quickshell.screens[0]?.name ?? "")) : liveCardScreen
    readonly property bool restoreAllowed: Compositor.lockRestore
    property bool restoreBlocked: false
    readonly property string other: preview ? String(fixture.other ?? "") : liveOther
    readonly property string userName: preview && fixture?.user ? String(fixture.user) : String(Quickshell.env("USER") ?? "")

    // The card (FR-011, FR-014, FR-016): never the password.
    readonly property string card: preview ? (cards.includes(fixture.card) ? fixture.card : "ready") : liveCard
    readonly property int length: preview ? (fixtureLength >= 0 ? fixtureLength : Number(fixture.length ?? 0)) : liveLength
    readonly property bool capsLock: preview ? fixture.capsLock === true : liveCaps
    readonly property int lockoutLeft: preview ? Number(fixture.lockoutLeft ?? 0) : liveLockoutLeft
    readonly property string message: {
        if (card === "lockedOut")
            return Strings.lock.lockedOut.arg(clockText(lockoutLeft));
        if (card === "failed")
            return Strings.lock.failed;
        if (card === "checking")
            return "";
        return capsLock ? Strings.lock.capsLock : "";
    }
    readonly property bool messageIsError: card === "failed" || card === "lockedOut"

    // Convenience for the other fronts: the session is locked (B reads this), or a lock is on screen.
    readonly property bool locked: state === "locked"
    readonly property bool covering: ["requested", "entering", "locked", "leaving"].includes(state)

    // --- what the lock screen binds to (LockScreen.qml) ----------------------------------------------
    // The WlSessionLock: from the lock until the panels have left (then the overlay's triangles take
    // the desktop back, FR-006).
    property bool released: false
    readonly property bool sessionLocked: !preview && real && (liveState === "locked" || (liveState === "leaving" && !released))
    // The overlay over the desktop (namespace yorha-popup, no compositor animation): "" | "in" (the
    // triangles cover, entering) | "cover" (the paper whole: after the triangles until the lock shows,
    // and before the unlock) | "out" (the triangles leave, on the unlocked desktop).
    property string overlay: ""
    // The triangles need the menus' shader (popup/shaders/triangles.frag.qsb, built in the VM) and
    // motion; without either, the cut (FR-005, FR-013).
    readonly property bool trianglesOk: !Tokens.instant && shaderProbe.loaded
    FileView {
        id: shaderProbe
        path: Quickshell.shellDir + "/popup/shaders/triangles.frag.qsb"
        blockLoading: true
        printErrors: false
    }
    // The panels: "in" (rising), "out" (leaving in 120 ms, FR-006). The views follow it.
    readonly property bool panelsLeaving: state === "leaving"
    // A wrong password: the card's screen runs the boot's interference (FR-016).
    signal failedAttempt()

    // The compositor's answer (WlSessionLock.secure), from the lock screen.
    property bool surfaceSecure: false
    function setSecure(secure: bool): void {
        if (surfaceSecure === secure)
            return;
        surfaceSecure = secure;
        console.info(`lock: compositor secure=${secure}`);
        if (!secure || preview)
            return;
        Logind.setLockedHint(true);
        if (overlay === "cover")
            overlayDone.restart();
        lockConfirmed();
        if (wakePending) {
            // The machine woke before this lock was confirmed: watch its surfaces now.
            wakePending = false;
            wakeBegin("woke before the lock was confirmed");
        } else if (liveSource === "restore" && restoredAfterGuard) {
            // The wake guard restarted the last shell: the key hint still counts from here.
            restoredAfterGuard = false;
            wakeAt = Date.now();
            wakeKeys = 0;
            hintTimer.restart();
            console.info("lock: locked again after the wake guard's restart; counting keys for the hint");
        }
    }
    Timer {
        // The lock surfaces are up: the entry overlay can go (one more frame or two, B13).
        id: overlayDone
        interval: 150
        onTriggered: if (root.overlay === "cover" && root.liveState === "locked") root.overlay = ""
    }

    signal lockConfirmed()
    signal unlocked()

    function screenList(): var {
        const out = [];
        for (const s of Quickshell.screens)
            out.push(s);
        return out;
    }

    function clockText(seconds: int): string {
        const s = Math.max(0, seconds);
        return `${Math.floor(s / 60)}:${s % 60 < 10 ? "0" : ""}${s % 60}`;
    }
    function hhmm(d: var): string {
        return `${d.getHours() < 10 ? "0" : ""}${d.getHours()}:${d.getMinutes() < 10 ? "0" : ""}${d.getMinutes()}`;
    }

    // --- asking (contracts/servicos.md) ---------------------------------------------------------------
    // Already locked or entering: nothing (one lock only). Another locker: heldByOther.
    function lock(source: string): void {
        const src = sources.includes(source) ? source : "menu";
        if (Fixtures.active) {
            console.info(`lock: lock(${src}) under a fixture: nothing locks`);
            return;
        }
        if (!real) {
            // No session lock here (NullBackend): POWER › Lock keeps `loginctl lock-session` (Session.qml).
            console.info(`lock: lock(${src}) asked, but this compositor has no session lock`);
            return;
        }
        if (src === "lid" && liveState === "entering") {
            // The lid closes during the menu's triangles: the cut wins, the session locks now (spec edge case).
            console.info("lock: lock(lid) during the triangles: the cut wins");
            entryDone();
            return;
        }
        if (covering || checkingOther) {
            console.info(`lock: lock(${src}) asked while ${liveState}: one lock only`);
            return;
        }
        if (restoreBlocked) {
            // The compositor still holds the dead lock (B2): asking again would kill the shell.
            console.info(`lock: lock(${src}) refused: the session is still locked by the compositor (restore off)`);
            return;
        }
        if (liveState === "heldByOther") {
            console.info(`lock: lock(${src}) asked while ${liveOther} holds the session`);
            return;
        }
        pendingSource = src;
        checkingOther = true;
        otherCheck.running = true;
    }
    property string pendingSource: ""
    property bool checkingOther: false

    // R6: a known locker alive, or LockedHint set while we don't hold the lock (B4: the compositor refuses
    // nobody). Printed: the locker's name, "logind" for the hint, or nothing.
    Process {
        id: otherCheck
        command: ["sh", "-c", "for p in hyprlock swaylock gtklock waylock; do pgrep -x \"$p\" >/dev/null && { echo \"$p\"; exit 0; }; done; "
            + "busctl --system get-property org.freedesktop.login1 \"$1\" org.freedesktop.login1.Session LockedHint 2>/dev/null",
            "sh", Logind.sessionPath]
        environment: Product.plainEnv
        stdout: StdioCollector {
            onStreamFinished: root.otherChecked(text.trim())
        }
    }
    function otherChecked(out: string): void {
        checkingOther = false;
        const src = pendingSource;
        pendingSource = "";
        if (covering)
            return;
        let who = "";
        if (/^[a-z]+$/.test(out))
            who = out;
        else if (out === "b true" && src !== "restore")
            who = "logind";
        if (who !== "") {
            liveOther = who;
            liveState = "heldByOther";
            console.info(`lock: another locker holds the session (${who}); nothing on screen (R6, FR-055)`);
            otherPoll.start();
            return;
        }
        begin(src);
    }
    // heldByOther ends when the other one is gone.
    Timer {
        id: otherPoll
        interval: 2000
        repeat: true
        onTriggered: if (!otherGone.running) otherGone.running = true
    }
    Process {
        id: otherGone
        command: otherCheck.command
        environment: Product.plainEnv
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                if (root.liveState !== "heldByOther") {
                    otherPoll.stop();
                    return;
                }
                if (/^[a-z]+$/.test(out) || out === "b true")
                    return;
                otherPoll.stop();
                console.info(`lock: ${root.liveOther} is gone; open`);
                root.liveOther = "";
                root.liveState = "open";
            }
        }
    }

    function begin(src: string): void {
        liveSource = src;
        liveLockedAt = hhmm(new Date());
        liveCardScreen = pickScreen(Compositor.focusedScreen);
        liveCard = "ready";
        liveLength = 0;
        secret = "";
        released = false;
        writeMarker(src);
        readCaps();
        readFaillock();
        console.info(`lock: lock(${src}), the card on ${liveCardScreen || "-"}`);
        liveState = "requested";
        if (src === "menu" && trianglesOk) {
            overlay = "in";
            liveState = "entering";
            entryGuard.restart();
        } else {
            // The cut: the overlay's paper goes up first, then the lock. Hyprland draws the desktop between a lock's
            // request and its surfaces' first frame (seen after a crash, on 0.56 and 0.57, with an idle shell too);
            // with the paper on top of the desktop that frame is paper as well.
            overlay = "cover";
            coverFirst.restart();
        }
    }
    Timer {
        id: coverFirst
        interval: 150
        onTriggered: if (root.liveState === "requested") root.liveState = "locked"
    }
    // The overlay calls this when its triangles have covered the screen (Tokens.motion.openTris).
    function entryDone(): void {
        entryGuard.stop();
        if (liveState !== "entering")
            return;
        overlay = "cover";
        liveState = "locked";
    }
    Timer {
        // If the overlay never reports (a broken shader, a screen gone), lock anyway.
        id: entryGuard
        interval: Tokens.motion.openTris + 400
        onTriggered: root.entryDone()
    }

    // The screen in focus if it is there, else the first (FR-059).
    function pickScreen(want: string): string {
        const list = screenList();
        if (list.some(s => s.name === want))
            return want;
        return list.length > 0 ? String(list[0].name) : "";
    }

    // --- the marker (data-model.md) ---------------------------------------------------------------------
    readonly property string markerDir: Product.runtimeDir
    readonly property string markerPath: markerDir + "/lock.state"
    function writeMarker(src: string): void {
        const text = `locked=1\nsource=${src}\nrequestedAt=${Math.floor(Date.now() / 1000)}\nsleepCount=${Logind.sleepCount}\nsession=${Logind.sessionId}\n`;
        markerWrite.command = ["sh", "-c", "mkdir -p \"$1\" && printf '%s' \"$2\" > \"$1/lock.state.tmp\" && mv -f \"$1/lock.state.tmp\" \"$1/lock.state\"",
                               "sh", markerDir, text];
        markerWrite.running = true;
    }
    Process {
        id: markerWrite
    }
    Process {
        id: markerRemove
        command: ["rm", "-f", root.markerPath]
    }
    FileView {
        id: markerFile
        path: root.markerPath
        blockLoading: true
        printErrors: false
    }

    // --- the start: the way back after a crash (FR-020) ------------------------------------------------
    property bool startDecided: false
    function decideStart(): void {
        if (startDecided || Fixtures.active)
            return;
        startDecided = true;
        startGuard.stop();
        readGuardLog();
        markerFile.reload();
        const text = markerFile.loaded ? markerFile.text() : "";
        let marker = /(^|\n)locked=1/.test(text);
        // The marker is this session's: the runtime folder outlives a session ended from a TTY while the user
        // has another one open, and a new login must not start locked.
        const sess = /(^|\n)session=([^\n]*)/.exec(text);
        if (marker && sess && sess[2] !== "" && Logind.sessionId !== "" && sess[2] !== Logind.sessionId) {
            console.info(`lock: a lock marker of session ${sess[2]}, not this one (${Logind.sessionId}): dropped`);
            markerRemove.running = true;
            marker = false;
        }
        if (!marker) {
            // A LockedHint left on by a shell that died while unlocking is ours, and stale (no marker,
            // no locker): clear it, or every later lock would read as another locker's.
            if (Logind.lockedHint && real)
                staleHint.running = true;
            return;
        }
        if (!real) {
            console.info("lock: a lock marker at start, but this compositor has no session lock");
            return;
        }
        if (Compositor.lockRestore) {
            console.info("lock: the session was locked (marker); locking again with the cut (FR-020)");
            lock("restore");
        } else {
            restoreBlocked = true;
            console.info("lock: the session was locked (marker), but misc:allow_session_lock_restore is off: not asking again (B2); the way out is the TTY (FR-021)");
        }
    }
    Process {
        id: staleHint
        command: ["sh", "-c", "for p in hyprlock swaylock gtklock waylock; do pgrep -x \"$p\" >/dev/null && exit 1; done; exit 0"]
        onExited: code => {
            if (code === 0 && !root.covering) {
                console.info("lock: LockedHint was left on with no lock and no locker: cleared");
                Logind.setLockedHint(false);
            }
        }
    }
    Connections {
        target: Compositor
        function onLockRestoreRead(): void {
            root.decideStart();
        }
    }
    Timer {
        // getoption never answered: unknown counts as off (contracts/adaptador.md).
        id: startGuard
        interval: 5000
        onTriggered: root.decideStart()
    }
    Component.onCompleted: {
        if (Fixtures.active)
            return;
        if (Compositor.lockRestoreKnown)
            Qt.callLater(root.decideStart);
        else
            startGuard.start();
    }

    // --- the keyboard of any surface (B14) -------------------------------------------------------------
    // The text lives here only; the screen sees `length`.
    property string secret: ""
    readonly property bool typingAllowed: (state === "locked") && card !== "checking" && card !== "lockedOut"
    function type(text: string): void {
        const t = String(text).replace(/[\u0000-\u001f\u007f]/g, "");
        if (t === "" || !typingAllowed)
            return;
        if (preview) {
            fixtureLength = length + t.length;
            return;
        }
        secret += t;
        liveLength = secret.length;
        liveCard = "typing";
    }
    function backspace(): void {
        if (!typingAllowed || length === 0)
            return;
        if (preview) {
            fixtureLength = length - 1;
            return;
        }
        // One character (a surrogate pair counts as one).
        const n = secret.length >= 2 && /[\udc00-\udfff]/.test(secret[secret.length - 1]) ? 2 : 1;
        secret = secret.slice(0, -n);
        liveLength = secret.length;
        liveCard = liveLength > 0 ? "typing" : "ready";
    }
    function clear(): void {
        if (!typingAllowed)
            return;
        if (preview) {
            fixtureLength = 0;
            return;
        }
        secret = "";
        liveLength = 0;
        liveCard = "ready";
    }
    // Caps Lock (FR-016): the keyboard's LED where the kernel has one, and the case of the letters typed
    // (a capital without Shift, a small one with it).
    function noteKey(text: string, shift: bool): void {
        if (preview || state !== "locked")
            return;
        const c = String(text);
        if (c.length === 1 && c.toLowerCase() !== c.toUpperCase())
            letterCaps = (c === c.toUpperCase()) !== shift;
        capsSoon.restart();
    }
    property bool letterCaps: false
    property bool ledCaps: false
    function setLedCaps(on: bool): void {
        if (ledCaps && !on)
            letterCaps = false;
        ledCaps = on;
        liveCaps = ledCaps || letterCaps;
    }
    onLetterCapsChanged: liveCaps = ledCaps || letterCaps
    function readCaps(): void {
        if (!capsProc.running)
            capsProc.running = true;
    }
    Timer {
        id: capsSoon
        interval: 60
        onTriggered: root.readCaps()
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.real && root.liveState === "locked"
        onTriggered: root.readCaps()
    }
    Process {
        id: capsProc
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.setLedCaps(text.split("\n").some(l => Number(l.trim()) > 0))
        }
    }

    // --- the password (R4, B5) --------------------------------------------------------------------------
    // An empty field never reaches PAM (FR-016); checking holds the keys and Enter.
    function submit(): void {
        if (preview || liveState !== "locked" || liveLength === 0 || liveCard === "checking" || liveCard === "lockedOut")
            return;
        Sounds.play("confirm");
        liveCard = "checking";
        pamLockedSeen = false;
        pamDecided = false;
        pamGuard.restart();
        console.info("lock: checking the password (PAM, login)");
        if (!pam.start()) {
            console.info("lock: PAM didn't start");
            pamDone(false);
        }
    }
    property bool pamLockedSeen: false
    property bool pamDecided: false
    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) {
                // Locked out by faillock already: the password isn't sent at all.
                const answer = root.pamLockedSeen ? "" : root.secret;
                root.secret = "";
                respond(answer);
                return;
            }
            if (/locked due to|left to unlock/i.test(message))
                root.pamLockedSeen = true;
        }
        onCompleted: result => root.pamDone(result === PamResult.Success)
        onError: error => {
            console.info(`lock: PAM error ${error}`);
            root.pamDone(false);
        }
    }
    Timer {
        // PAM that never answers: abort and say it failed.
        id: pamGuard
        interval: 30000
        onTriggered: {
            if (root.liveCard !== "checking")
                return;
            console.info("lock: PAM took over 30 s; aborted");
            pam.abort();
            root.pamDone(false);
        }
    }
    function pamDone(ok: bool): void {
        if (pamDecided || liveCard !== "checking")
            return;
        pamDecided = true;
        pamGuard.stop();
        secret = "";
        if (ok) {
            console.info("lock: password accepted");
            liveLength = 0;
            leave();
            return;
        }
        liveLength = 0;
        liveCard = "failed";
        console.info(`lock: authentication failed${pamLockedSeen ? " (attempts locked)" : ""}`);
        Sounds.play("error");
        failedAttempt();
        readFaillock();
    }

    // Locked out (B5): the last failures of the series from `faillock --user`, and faillock.conf's
    // numbers (Arch's defaults when commented out: deny 3, unlock_time 600, fail_interval 900).
    property var lockoutUntil: null
    FileView {
        id: faillockConf
        path: "/etc/security/faillock.conf"
        blockLoading: true
        printErrors: false
    }
    function confNumber(name: string, fallback: int): int {
        const m = new RegExp(`^\\s*${name}\\s*=\\s*(\\S+)`, "m").exec(faillockConf.loaded ? faillockConf.text() : "");
        if (!m)
            return fallback;
        if (m[1] === "never")
            return 0;
        const n = Number(m[1]);
        return isFinite(n) ? n : fallback;
    }
    function readFaillock(): void {
        if (!real || faillockProc.running)
            return;
        faillockConf.reload();
        faillockProc.running = true;
    }
    Process {
        id: faillockProc
        command: ["faillock", "--user", root.userName]
        environment: Product.plainEnv
        stdout: StdioCollector {
            onStreamFinished: root.faillockRead(text)
        }
    }
    function faillockRead(text: string): void {
        const deny = confNumber("deny", 3);
        const unlockTime = confNumber("unlock_time", 600);
        const interval = confNumber("fail_interval", 900);
        const times = [];
        for (const line of text.split("\n")) {
            const m = /^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d)\s.*\sV\s*$/.exec(line);
            if (m)
                times.push(new Date(`${m[1]}T${m[2]}`).getTime());
        }
        times.sort((a, b) => a - b);
        const last = times.length > 0 ? times[times.length - 1] : 0;
        const series = times.filter(t => last - t <= interval * 1000).length;
        if (deny <= 0 || series < deny) {
            if (liveCard === "lockedOut")
                endLockout();
            return;
        }
        if (unlockTime === 0) {
            // unlock_time = never: only root unlocks; no countdown.
            lockoutUntil = null;
            liveLockoutLeft = 0;
            liveCard = "lockedOut";
            return;
        }
        const until = last + unlockTime * 1000;
        if (until <= Date.now()) {
            if (liveCard === "lockedOut")
                endLockout();
            return;
        }
        lockoutUntil = until;
        tickLockout();
        if (liveCard !== "lockedOut") {
            liveCard = "lockedOut";
            secret = "";
            liveLength = 0;
            console.info(`lock: attempts locked by faillock for ${clockText(liveLockoutLeft)}`);
        }
    }
    function tickLockout(): void {
        if (lockoutUntil === null)
            return;
        liveLockoutLeft = Math.max(0, Math.ceil((lockoutUntil - Date.now()) / 1000));
        if (liveLockoutLeft === 0)
            endLockout();
    }
    function endLockout(): void {
        lockoutUntil = null;
        liveLockoutLeft = 0;
        if (liveCard === "lockedOut") {
            liveCard = "ready";
            console.info("lock: attempts unlocked");
        }
    }
    // The countdown, and faillock read again every 5 s (an admin's `faillock --reset` from a TTY ends it).
    property int lockoutTicks: 0
    Timer {
        interval: 1000
        repeat: true
        running: root.liveCard === "lockedOut"
        onTriggered: {
            root.tickLockout();
            if (++root.lockoutTicks % 5 === 0)
                root.readFaillock();
        }
    }

    // --- unlocking ---------------------------------------------------------------------------------------
    // The panels leave (120 ms), the overlay's paper goes under the lock, the lock goes, the triangles take
    // the paper away over the desktop (230 ms, FR-006). Reduced motion: the panels fade, then the cut.
    function leave(): void {
        if (liveState !== "locked")
            return;
        liveState = "leaving";
        overlay = trianglesOk ? "cover" : "";
        releaseTimer.restart();
    }
    Timer {
        id: releaseTimer
        interval: Tokens.instant ? 0 : Tokens.motion.leave
        onTriggered: {
            root.released = true;
            if (root.overlay === "cover") {
                root.overlay = "out";
                exitGuard.restart();
            } else {
                root.finishUnlock();
            }
        }
    }
    // The overlay calls this when its triangles are gone.
    function exitDone(): void {
        exitGuard.stop();
        if (liveState === "leaving")
            finishUnlock();
    }
    Timer {
        id: exitGuard
        interval: Tokens.motion.closeTris + 400
        onTriggered: root.exitDone()
    }
    function finishUnlock(): void {
        wakeStop();
        guardSay("ok");
        overlay = "";
        markerRemove.running = true;
        Logind.setLockedHint(false);
        secret = "";
        liveLength = 0;
        liveCard = "ready";
        liveSource = "";
        liveState = "open";
        released = false;
        console.info("lock: unlocked");
        unlocked();
    }
    // logind's Unlock (Logind calls this; `loginctl unlock-session` with the shell up, FR-021).
    function unlockedBySystem(): void {
        if (preview || !real)
            return;
        if (liveState === "heldByOther")
            return;
        if (liveState === "entering" || liveState === "requested") {
            // Not locked yet: nothing to unlock but the overlay and the marker.
            entryGuard.stop();
            coverFirst.stop();
            console.info("lock: logind asked to unlock before the lock: cancelled");
            finishUnlock();
            return;
        }
        if (liveState !== "locked")
            return;
        console.info("lock: logind asked to unlock");
        if (liveCard === "checking") {
            pamDecided = true;
            pamGuard.stop();
            pam.abort();
        }
        leave();
    }

    // The card's screen went away: the first screen left takes it, with what was typed and the state of
    // the check (FR-062). It stays there when the old one comes back.
    function screenGone(name: string): void {
        if (preview || name !== liveCardScreen)
            return;
        const next = screenList().find(s => s.name !== name)?.name ?? "";
        console.info(`lock: the card's screen ${name} is gone; the card moves to ${next || "-"}`);
        liveCardScreen = next;
    }
    Connections {
        target: Quickshell
        function onScreensChanged(): void {
            if (root.preview || !root.covering || root.liveCardScreen === "")
                return;
            if (!root.screenList().some(s => s.name === root.liveCardScreen))
                root.screenGone(root.liveCardScreen);
        }
    }

    // --- after a wake (spec 017, FR-075 to FR-077, fix-bloqueio-acordar) --------------------------------
    // On the owner's notebook (11.11: NVIDIA, s2idle) the lock surfaces drew nothing after a wake; only a new
    // shell, with fresh surfaces and the marker's restore, drew again. So, with the session locked:
    //   - At PrepareForSleep(true) a guard starts: a child `sh`, outside the GUI thread (a GUI thread stuck on
    //     the GPU's fences can't watch itself, as the lab's VM shows after its wake, research B11). After the
    //     wake it waits for this shell's word, and restarts the shell when none comes (TERM, then KILL, as
    //     `yorha shell restart` does). The supervisor starts a new one and the marker locks it again (FR-020).
    //   - At PrepareForSleep(false) every surface is asked for a frame, and the frames each one presents are
    //     counted (frameSwapped of the surface's window). All drew within 2 s: the guard is told "ok".
    //     Otherwise the views are made again inside the same surfaces (Quickshell 0.3.2 can't replace a lock
    //     surface while locked: setSurfaceComponent refuses, and WlSessionLock only adds surfaces for new
    //     screens), and if 2 s later some surface is still silent, the guard restarts the shell.
    //   - Both restarts only where the compositor allows the restore (misc:allow_session_lock_restore): with it
    //     off a new shell would die in a loop (B2); one log line, and the way out is the TTY (FR-021).
    //   - Nothing here ever unlocks (Q2): a restart leaves the session locked by the compositor.
    //   - The log gets each surface's frames and time to its first frame, and the keys that reached the card
    //     (a count, never what they were). 60 s after the wake with no key, the key bar says how to restart
    //     the shell from a TTY (noKeysHint); it unlocks nothing.
    // A screen that is off (Idle's screen off, dpms) isn't expected to draw.
    property var lockSurfaces: []          // the screen names of the lock surfaces alive
    property var wakeFrames: ({})          // name → { frames, firstMs } since the wake
    property double wakeAt: 0              // ms; 0 = no wake being counted
    property string wakeStage: ""          // "" | "watch" | "rebuilt" | "restart" | "done"
    readonly property bool wakeWatching: wakeStage === "watch" || wakeStage === "rebuilt"
    property bool wakeTold: false          // the guard heard "ok" for this wake
    property bool wakePending: false       // woke while the lock was on its way
    property int wakeKeys: 0
    property bool noKeysHint: false
    property bool restoredAfterGuard: false
    signal wakeFrameWanted()               // every surface: render a frame now
    signal viewsRebuildWanted()            // every surface: make its view again

    function surfaceUp(name: string): void {
        lockSurfaces = lockSurfaces.concat([name]);
    }
    function surfaceDown(name: string): void {
        const i = lockSurfaces.indexOf(name);
        if (i >= 0)
            lockSurfaces = lockSurfaces.slice(0, i).concat(lockSurfaces.slice(i + 1));
    }
    // The surfaces that must draw: all of them. A screen that is off (dpms) doesn't present, so it counts as silent;
    // the wake turns every screen on first (Idle.lightAll) and the watch asks again before judging.
    function expectedSurfaces(): var {
        // Never sleep keeps the built-in screen off under a closed lid (FR-082): no frame is expected from it.
        return lockSurfaces.filter(n => !Idle.keptOff.includes(n));
    }
    function screenOff(name: string): bool {
        return Compositor.screenPowerStates[name] === false || Idle.screenOffByUs.includes(name);
    }
    function surfaceFrame(name: string): void {
        if (!wakeWatching)
            return;
        if (testStall === "all" || (testStall === "view" && wakeStage === "watch"))
            return;
        const f = wakeFrames[name] ?? { frames: 0, firstMs: -1 };
        f.frames += 1;
        if (f.firstMs < 0)
            f.firstMs = Date.now() - wakeAt;
        wakeFrames[name] = f;
        if (!wakeTold) {
            const want = expectedSurfaces();
            if (want.length > 0 && want.every(n => (wakeFrames[n]?.frames ?? 0) > 0)) {
                wakeTold = true;
                guardSay("ok");
                console.info(`lock: every lock surface drew after the wake (${Date.now() - wakeAt} ms${wakeStage === "rebuilt" ? ", after making the views again" : ""})`);
            }
        }
    }
    function framesText(): string {
        const parts = lockSurfaces.map(n => {
            const f = wakeFrames[n];
            const off = screenOff(n) ? " (screen off)" : "";
            return f ? `${n} ${f.frames} frame(s), first at ${f.firstMs} ms${off}` : `${n} no frame${off}`;
        });
        return parts.length > 0 ? parts.join("; ") : "no lock surface";
    }

    // Logind, at PrepareForSleep(true), after asking the lock (or with it held already).
    function sleepStarting(): void {
        if (preview || !real)
            return;
        wakeStop();
        wakePending = false;
        if (!covering && !checkingOther && pendingSource === "")
            return;
        if (!restoreAllowed) {
            console.info("lock: no wake guard: misc:allow_session_lock_restore is off, so a new shell couldn't lock again (B2); the way out is the TTY (FR-021)");
            return;
        }
        guardToken = String(Date.now());
        guardSay("sleep");
        if (!guard.running)
            guardRun();
    }
    // Logind, at PrepareForSleep(false).
    function woke(): void {
        if (preview || !real)
            return;
        if (liveState === "locked" && surfaceSecure) {
            wakeBegin("wake");
            return;
        }
        if (covering || checkingOther) {
            wakePending = true;
            guardSay("awake");
            console.info(`lock: awake while the lock is ${liveState}; its surfaces are watched once it's confirmed`);
            return;
        }
        guardSay("ok");
    }
    function wakeBegin(why: string): void {
        wakeAt = Date.now();
        wakeFrames = {};
        wakeKeys = 0;
        noKeysHint = false;
        wakeTold = false;
        wakeStage = "watch";
        guardSay("awake");
        // Idle turned the screens on at this wake already (its Connections run first); anything still off is asked again.
        const justLit = Date.now() - Idle.litAtWake < 2000;
        const lit = justLit ? [] : Idle.lightAll("wake, lock");
        const slow = justLit || lit.length > 0;
        console.info(`lock: awake and locked (${why}); asking ${lockSurfaces.length} lock surface(s) for a frame${slow ? " (screens just turned on)" : ""}`);
        wakeFrameWanted();
        // A screen coming back from dpms off takes its time: the first look waits longer then.
        wakeTimer.interval = slow ? 3500 : 2000;
        wakeTimer.restart();
        hintTimer.restart();
    }
    function wakeStop(): void {
        wakeTimer.stop();
        hintTimer.stop();
        wakeStage = "";
        wakeAt = 0;
        noKeysHint = false;
        testStall = "";
    }
    Timer {
        id: wakeTimer
        interval: 2000
        onTriggered: root.wakeCheck()
    }
    function wakeCheck(): void {
        if (liveState !== "locked") {
            wakeStop();
            guardSay("ok");
            return;
        }
        const want = expectedSurfaces();
        const missing = want.filter(n => (wakeFrames[n]?.frames ?? 0) === 0);
        console.info(`lock: ${wakeStage === "rebuilt" ? "after making the views again" : "2 s after the wake"}: ${framesText()}; ${wakeKeys} key(s) reached the card`);
        if (missing.length === 0) {
            wakeStage = "done";
            if (!wakeTold) {
                wakeTold = true;
                guardSay("ok");
                if (want.length === 0)
                    console.info("lock: no screen on to watch after the wake; the guard is let go");
            }
            return;
        }
        if (wakeStage === "watch") {
            console.info(`lock: no frame from ${missing.join(", ")} in ${Math.round(wakeTimer.interval / 1000)} s after the wake: making the lock views again (the lock stays)`);
            wakeStage = "rebuilt";
            Idle.lightAll("wake, no frame");
            viewsRebuildWanted();
            wakeFrameWanted();
            wakeTimer.interval = 2000;
            wakeTimer.restart();
            return;
        }
        // A screen still off after being asked on can't be fixed by a new shell: not a reason to restart.
        const lit = missing.filter(n => !screenOff(n));
        if (lit.length === 0) {
            wakeStage = "done";
            console.info(`lock: ${missing.join(", ")} still off (dpms) after being asked on: not restarting for a screen that is off`);
            if (!wakeTold) {
                wakeTold = true;
                guardSay("ok");
            }
            return;
        }
        wakeStage = "restart";
        if (!restoreAllowed) {
            console.info(`lock: still no frame from ${missing.join(", ")}, and misc:allow_session_lock_restore is off: not restarting (a new shell couldn't lock again, B2); the way out is the TTY (FR-021)`);
            return;
        }
        console.info(`lock: still no frame from ${missing.join(", ")} after making the views again: restarting the shell; the marker locks the new one again (FR-020)`);
        if (guardToken === "")
            guardToken = String(Date.now());
        guardSay("restart");
        if (!guard.running)
            guardRun();
    }
    // Keys reaching any surface (LockScreen), counted only.
    function keyArrived(): void {
        if (wakeAt <= 0 || preview)
            return;
        wakeKeys += 1;
        if (wakeKeys === 1)
            console.info(`lock: the first key since the wake reached the card ${Date.now() - wakeAt} ms after it (keys are counted, never kept)`);
        if (noKeysHint) {
            noKeysHint = false;
            console.info("lock: a key arrived; the key hint is gone");
        }
        hintTimer.stop();
    }
    Timer {
        id: hintTimer
        interval: Math.round(60000 / Idle.scale)
        onTriggered: {
            if (root.liveState !== "locked" || root.wakeKeys > 0)
                return;
            root.noKeysHint = true;
            console.info(`lock: no key reached the card in ${Math.round(interval / 1000)} s since the wake: the key bar shows the way out from a TTY`);
        }
    }

    // The guard (a child of this shell; it ends with it, and checks that the shell it watches is alive). The
    // shell talks to it through $XDG_RUNTIME_DIR/<name>/wake-guard: "<word> <token>", the token one per sleep:
    //   sleep    a new sleep: wait for the wake again
    //   awake    this shell saw the wake: it has GUARD_AFTER s to say ok or restart
    //   ok       every surface drew (or the session isn't locked): the guard ends
    //   restart  restart now
    // The wake is the kernel's suspend count going up, or "awake"; with no word GUARD_BASE s after the
    // count went up, or none GUARD_AFTER s after "awake", it restarts the shell. Its lines go to wake-guard.log,
    // which the next shell prints into its log.
    readonly property string guardPath: markerDir + "/wake-guard"
    readonly property int guardBase: 15
    readonly property int guardAfter: 6
    property string guardToken: ""
    FileView {
        id: guardFile
        path: root.guardPath
        printErrors: false
    }
    function guardSay(word: string): void {
        if (guardToken === "" || preview || !real)
            return;
        if (word === "ok" && !guard.running)
            return;
        guardFile.setText(`${word} ${guardToken}\n`);
    }
    function guardRun(): void {
        guard.command = ["sh", "-c", guardScript, "sh", guardPath, String(Quickshell.processId), guardToken, String(guardBase), String(guardAfter)];
        guard.running = true;
    }
    readonly property string guardScript: 'f=$1; qs=$2; tok=$3; base=$4; after=$5\n'
        + 'say() { printf "%s %s\\n" "$(date +%s%3N)" "$*" >> "$f.log"; }\n'
        + 'count() { cat /sys/power/suspend_stats/success 2>/dev/null || echo 0; }\n'
        + 'n0=$(count); woke=0; left=0; seen=""\n'
        + 'say "wake guard up for shell $qs (suspend count $n0)"\n'
        + 'while kill -0 "$qs" 2>/dev/null; do\n'
        + '  s=$(head -c 80 "$f" 2>/dev/null); w=${s%% *}; t=${s#* }; t=${t%%[!0-9]*}\n'
        + '  if [ "$w" = sleep ] && [ "$t" != "$tok" ]; then tok=$t; woke=0; n0=$(count); say "another sleep (suspend count $n0)"; fi\n'
        + '  if [ "$t" = "$tok" ]; then\n'
        + '    case $w in\n'
        + '      ok) say "the shell drew after the wake (or isn\'t locked): guard done"; exit 0 ;;\n'
        + '      restart) say "the shell asked for its restart"; break ;;\n'
        + '    esac\n'
        + '  else w=""; fi\n'
        + '  if [ "$w" = awake ] && [ "$seen" != "$s" ]; then woke=1; left=$((after * 2)); say "the shell saw the wake: $after s for its frames"; fi\n'
        + '  seen=$s\n'
        + '  if [ $woke = 0 ] && [ "$(count)" != "$n0" ]; then woke=1; left=$((base * 2)); say "the kernel woke (suspend count $n0 -> $(count)); $base s for the shell\'s word"; fi\n'
        + '  if [ $woke = 1 ]; then left=$((left - 1)); [ $left -le 0 ] && { say "no word from the shell after the wake: restarting it"; break; }; fi\n'
        + '  sleep 0.5\n'
        + 'done\n'
        + 'kill -0 "$qs" 2>/dev/null || { say "shell $qs is gone"; exit 0; }\n'
        + 'kill -TERM "$qs" 2>/dev/null; kill -CONT "$qs" 2>/dev/null\n'
        + 'i=0; while kill -0 "$qs" 2>/dev/null && [ $i -lt 30 ]; do sleep 0.1; i=$((i + 1)); done\n'
        + 'kill -0 "$qs" 2>/dev/null && { say "shell $qs did not end on TERM: KILL"; kill -KILL "$qs" 2>/dev/null; }\n'
        + 'say "shell $qs ended; its supervisor starts a new one, and the marker locks it again"\n'
    Process {
        id: guard
        onRunningChanged: console.info(`lock: wake guard ${running ? "up" : "down"}`)
    }
    // At start: the last guard's lines, into this shell's log (the restart it caused is explained here).
    FileView {
        id: guardLog
        path: root.guardPath + ".log"
        blockLoading: true
        printErrors: false
    }
    function readGuardLog(): void {
        guardLog.reload();
        const text = guardLog.loaded ? String(guardLog.text()).trim() : "";
        if (text === "")
            return;
        for (const line of text.split("\n").slice(-20))
            console.info(`lock: wake guard (last shell): ${line}`);
        restoredAfterGuard = /restarting it|asked for its restart/.test(text) && /ended; its supervisor/.test(text);
        guardLogRemove.running = true;
    }
    Process {
        id: guardLogRemove
        command: ["rm", "-f", root.guardPath + ".log", root.guardPath]
    }

    // Tests (YORHA_LOCK_TEST=1 in the environment only, never in the catalog, like YORHA_IDLE_SCALE): the
    // wake path with the session really locked, without a suspend (the lab's VM draws nothing after one, B11).
    //   ok        the wake as it is
    //   stall     the surfaces' frames are ignored until the views are made again
    //   stallAll  ignored always: the restart
    //   freeze    the shell says it saw the wake and stops itself (kill -STOP): the guard's own restart
    readonly property bool testHooks: Quickshell.env("YORHA_LOCK_TEST") === "1"
    property string testStall: ""
    function testWake(mode: string): string {
        if (!testHooks)
            return "error: only with YORHA_LOCK_TEST=1";
        if (!["ok", "stall", "stallAll", "freeze"].includes(mode))
            return "error: testWake takes ok, stall, stallAll or freeze";
        if (preview || !real || liveState !== "locked" || !surfaceSecure)
            return "error: only with the session locked for real";
        console.info(`lock: test wake (${mode})`);
        sleepStarting();
        if (mode === "freeze") {
            guardSay("awake");
            Quickshell.execDetached(["sh", "-c", "sleep 1; kill -STOP \"$1\"", "sh", String(Quickshell.processId)]);
            return "ok";
        }
        wakeBegin(`test ${mode}`);
        testStall = mode === "stall" ? "view" : mode === "stallAll" ? "all" : "";
        return "ok";
    }

    // --- tests (contracts/ipc.md) ---------------------------------------------------------------------
    // Under a fixture only: the screen in `state` (a lock state or a card state).
    function setFixtureState(name: string): string {
        if (!preview)
            return "error: only under a fixture";
        if (!states.includes(name))
            return `error: not a state (${states.join(", ")})`;
        fixtureState = name;
        return "ok";
    }
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            root.fixtureState = "";
            root.fixtureLength = -1;
        }
    }

    onStateChanged: console.info(`lock: state ${state}${preview ? " (fixture)" : ""}, source ${source || "-"}`)
    onCardChanged: if (!preview) console.info(`lock: card ${card}`)

    function dump(): var {
        return {
            state: state,
            confirmed: confirmed,
            source: source,
            lockedAt: lockedAt,
            cardScreen: cardScreen,
            screens: screenList().map(s => ({ name: s.name, card: s.name === cardScreen, geometry: { x: s.x, y: s.y, w: s.width, h: s.height } })),
            card: card,
            length: length,
            capsLock: capsLock,
            lockoutLeft: lockoutLeft,
            message: message,
            restoreAllowed: restoreAllowed,
            restoreKnown: Compositor.lockRestoreKnown,
            restoreBlocked: restoreBlocked,
            other: other,
            preview: preview,
            sessionLocked: sessionLocked,
            overlay: overlay,
            trianglesOk: trianglesOk,
            lockedHint: Logind.lockedHint,
            holdingSleep: Logind.holdingSleep,
            neverSleep: { on: Settings.powerNeverSleep, holding: Logind.holdingLid, refused: Logind.lidHoldRefused, onAC: Battery.onAC },
            wake: {
                stage: wakeStage,
                surfaces: lockSurfaces,
                frames: wakeFrames,
                keys: wakeKeys,
                noKeysHint: noKeysHint,
                guard: guard.running,
                testHooks: testHooks
            },
            capabilities: { sessionLock: Compositor.supports("sessionLock"), screenPower: Compositor.supports("screenPower"), lidSwitch: Compositor.supports("lidSwitch") },
            idle: Idle.dump(),
            lid: Lid.dump(),
            sleep: Lid.sleepDump()
        };
    }
}
