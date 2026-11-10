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
            capabilities: { sessionLock: Compositor.supports("sessionLock"), screenPower: Compositor.supports("screenPower"), lidSwitch: Compositor.supports("lidSwitch") },
            idle: Idle.dump(),
            lid: Lid.dump(),
            sleep: Lid.sleepDump()
        };
    }
}
