pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// spec 017 (contracts/servicos.md, research R3): the shell and logind. Front B listens (`gdbus monitor`:
// Lock, Unlock, PrepareForSleep, LidClosed), holds the sleep with a `systemd-inhibit --mode=delay` child
// (never `block`, FR-037) and reads the lid's properties. Front 0 is the skeleton: this session's path,
// LockedHint (read once, written by setLockedHint), the suspend count, and the "lid" fixture's closed and
// rule. Every program is called by argv, never through a shell. With a fixture nothing reaches logind.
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

    readonly property bool lidFixed: Fixtures.has("lid")
    readonly property var lidFixture: lidFixed ? (Fixtures.get("lid") ?? {}) : null

    // The lid's properties (B12), front B reads them for real; with the fixture, its values.
    readonly property bool lidClosed: lidFixed ? lidFixture.closed === true : liveLidClosed
    property bool liveLidClosed: false
    readonly property bool docked: lidFixed ? lidFixture.otherScreenOn === true : liveDocked
    property bool liveDocked: false
    // { lid, docked, external }: HandleLidSwitch, HandleLidSwitchDocked, HandleLidSwitchExternalPower
    readonly property var rule: lidFixed && lidFixture.rule ? lidFixture.rule : liveRule
    property var liveRule: ({ lid: "suspend", docked: "ignore", external: "suspend" })

    // /sys/power/suspend_stats/success: readable by everyone; a number that went up means the machine
    // slept (B3b). Read at start; front B reads it again on every PrepareForSleep(false).
    readonly property int sleepCount: Number(String(sleepStats.loaded ? sleepStats.text() : "0").trim()) || 0
    FileView {
        id: sleepStats
        path: "/sys/power/suspend_stats/success"
        printErrors: false
    }
    function readSleepCount(): void {
        sleepStats.reload();
    }

    // The sleep delay child is alive (front B). Never `block`.
    property bool holdingSleep: false

    // LockedHint, as logind has it (FR-003): the shell keeps it equal to the real state. B3: Hyprland
    // doesn't touch it; the session's user may set it.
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
        suspendProc.running = true;
    }
    Process {
        id: suspendProc
        command: ["systemctl", "suspend"]
    }

    // From the `gdbus monitor` (front B).
    signal prepareForSleep(bool start)
    signal lockRequested()
    signal unlockRequested()

    Component.onCompleted: readLockedHint()

    function dump(): var {
        return {
            sessionPath: sessionPath,
            lidClosed: lidClosed,
            docked: docked,
            rule: rule,
            sleepCount: sleepCount,
            holdingSleep: holdingSleep,
            lockedHint: lockedHint
        };
    }
}
