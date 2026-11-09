pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../strings"

// spec 017 (contracts/servicos.md, data-model.md): the session lock's state. The contract is frozen in
// front 0 (T014); front A fills it: the real lock (the marker in $XDG_RUNTIME_DIR, the check for another
// locker, LockedHint, the restore after a crash) and the password through PAM.
// Front 0 is the skeleton: the "lock" fixture drives every field, and the lock screen shows it in preview
// windows instead of locking (FR-071); with a fixture nothing locks, unlocks, calls PAM, turns a screen
// off or suspends. Without a fixture, lock() only logs that it isn't implemented yet, and POWER › Lock
// keeps asking `loginctl lock-session`, as before the 017.
// The password itself never lives here in front 0: only how many characters were typed.
Singleton {
    id: root

    // --- the state (data-model.md) -------------------------------------------------------------------
    readonly property var states: ["open", "requested", "entering", "locked", "leaving", "heldByOther"]
    readonly property var sources: ["menu", "logind", "idle", "sleep", "lid", "restore"]
    readonly property var cards: ["ready", "typing", "checking", "failed", "lockedOut"]

    // The "lock" fixture (US10): { state, card, length, capsLock, lockoutLeft, cardScreen, source, other,
    // clock }. `lock fixture <state>` changes its state in memory.
    readonly property bool preview: Fixtures.has("lock")
    readonly property var fixture: preview ? (Fixtures.get("lock") ?? {}) : null
    property string fixtureState: ""
    property int fixtureLength: -1

    property string liveState: "open"
    property string liveSource: ""
    property string liveLockedAt: ""
    property string liveCardScreen: ""
    property string liveCard: "ready"
    property int liveLength: 0
    property string liveOther: ""

    readonly property string state: preview ? (fixtureState !== "" ? fixtureState : (states.includes(fixture.state) ? fixture.state : "locked")) : liveState
    readonly property bool confirmed: preview ? state === "locked" : surfaceSecure
    readonly property string source: preview ? String(fixture.source ?? "menu") : liveSource
    readonly property string lockedAt: preview ? String(fixture.clock ?? "") : liveLockedAt
    readonly property string cardScreen: preview ? String(fixture.cardScreen ?? (Quickshell.screens[0]?.name ?? "")) : liveCardScreen
    readonly property bool restoreAllowed: Compositor.lockRestore
    property bool restoreBlocked: false
    readonly property string other: preview ? String(fixture.other ?? "") : liveOther

    // The card (FR-011, FR-014, FR-016): never the password.
    readonly property string card: preview ? (cards.includes(fixture.card) ? fixture.card : "ready") : liveCard
    readonly property int length: preview ? (fixtureLength >= 0 ? fixtureLength : Number(fixture.length ?? 0)) : liveLength
    readonly property bool capsLock: preview ? fixture.capsLock === true : false
    readonly property int lockoutLeft: preview ? Number(fixture.lockoutLeft ?? 0) : 0
    readonly property string message: {
        if (card === "lockedOut")
            return Strings.lock.lockedOut.arg(clockText(lockoutLeft));
        if (card === "failed")
            return Strings.lock.failed;
        return capsLock ? Strings.lock.capsLock : "";
    }

    // Convenience for the other fronts: the session is locked (B reads this), or a lock is on screen.
    readonly property bool locked: state === "locked"
    readonly property bool covering: ["requested", "entering", "locked", "leaving"].includes(state)

    // The compositor's answer (WlSessionLock.secure), from the lock screen.
    property bool surfaceSecure: false
    function setSecure(secure: bool): void {
        if (surfaceSecure === secure)
            return;
        surfaceSecure = secure;
        console.info(`lock: compositor secure=${secure}`);
        if (secure)
            lockConfirmed();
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

    // --- asking (contracts/servicos.md) ---------------------------------------------------------------
    // Already locked or entering: nothing (one lock only). Another locker: heldByOther (front A).
    function lock(source: string): void {
        const src = sources.includes(source) ? source : "menu";
        if (preview) {
            console.info(`lock: lock(${src}) under a fixture: nothing locks`);
            return;
        }
        if (covering)
            return;
        console.info(`lock: lock(${src}) asked; the real lock is front A's, not implemented in front 0`);
        // Until then POWER › Lock keeps doing what it did before the 017 (Session.qml, T012).
        if (src === "menu")
            loginctlLock.running = true;
    }
    Process {
        id: loginctlLock
        command: ["loginctl", "lock-session"]
    }

    // The keyboard of any surface (B14). In front 0 only the count moves, under the fixture.
    function type(text: string): void {
        if (preview && state === "locked" && card !== "checking" && card !== "lockedOut")
            fixtureLength = length + String(text).length;
    }
    function backspace(): void {
        if (preview && length > 0 && card !== "checking")
            fixtureLength = length - 1;
    }
    function clear(): void {
        if (preview && card !== "checking")
            fixtureLength = 0;
    }
    // An empty field never reaches PAM (FR-016). PAM is front A's.
    function submit(): void {
        if (length === 0 || preview)
            return;
        console.info("lock: submit asked; PAM is front A's, not implemented in front 0");
    }
    // logind's Unlock (Logind calls this): front A.
    function unlockedBySystem(): void {
        if (preview || !covering)
            return;
        console.info("lock: logind asked to unlock; front A");
    }
    // The card's screen went away: the first screen left takes it (FR-062). front A.
    function screenGone(name: string): void {
        if (preview || name !== liveCardScreen)
            return;
        liveCardScreen = screenList().find(s => s.name !== name)?.name ?? "";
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
            lockedHint: Logind.lockedHint,
            holdingSleep: Logind.holdingSleep,
            capabilities: { sessionLock: Compositor.supports("sessionLock"), screenPower: Compositor.supports("screenPower"), lidSwitch: Compositor.supports("lidSwitch") },
            idle: Idle.dump(),
            lid: Lid.dump(),
            sleep: Lid.sleepDump()
        };
    }
}
