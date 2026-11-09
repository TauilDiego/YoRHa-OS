pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../strings"

// spec 017 (contracts/servicos.md, research R8, R9): what closing the lid does now, and how the machine
// sleeps. Power › Lid closed (sys.power.lid, read only) shows it through SysPower. The lid itself is
// handled inside the compositor (018's yorha-displays.lua, front C), so it works with the shell down;
// here the shell only reads and explains. Front C fills the real lid (the adapter's lidSwitch and
// lidState, asking for the suspend, the "didn't sleep" transmission); front 0 is the skeleton: the "lid"
// and "sleep" fixtures, the sleep modes the machine offers (/sys/power/mem_sleep, read only) and the last
// hardware sleep where the kernel measures it. The product never changes the sleep mode (D6).
Singleton {
    id: root

    readonly property bool lidFixed: Fixtures.has("lid")
    readonly property var lidFixture: lidFixed ? (Fixtures.get("lid") ?? {}) : null
    readonly property bool sleepFixed: Fixtures.has("sleep")
    readonly property var sleepFixture: sleepFixed ? (Fixtures.get("sleep") ?? {}) : null

    // A lid switch in the compositor (front C), or the fixture's.
    readonly property bool hasLid: lidFixed ? lidFixture.hasLid !== false : (Compositor.supports("lidSwitch") && Compositor.lidState !== null)
    // Another screen on besides the built-in one, in the arrangement in effect (FR-041). Front C.
    readonly property bool otherScreenOn: lidFixed ? lidFixture.otherScreenOn === true : false
    readonly property bool personBind: lidFixed ? lidFixture.personBind === true : (Compositor.lidState?.personBind === true)

    // What closing the lid does now (FR-046, FR-048): turnOff, suspend, hibernate, lockOnly, nothing,
    // personConfig. Without another screen, logind's rule (HandleLidSwitch), which the person's
    // logind.conf may change (FR-047).
    function actionOfRule(r: string): string {
        switch (r) {
        case "suspend":
        case "suspend-then-hibernate":
        case "hybrid-sleep":
            return "suspend";
        case "hibernate":
            return "hibernate";
        case "lock":
            return "lockOnly";
        }
        return "nothing";
    }
    readonly property string action: personBind ? "personConfig" : otherScreenOn ? "turnOff" : actionOfRule(String(Logind.rule?.lid ?? "suspend"))
    // The machine stays awake with the lid closed and no other screen (FR-047).
    readonly property bool staysAwake: !personBind && ["lockOnly", "nothing"].includes(actionOfRule(String(Logind.rule?.lid ?? "suspend")))

    // /sys/power/mem_sleep: "s2idle [deep]" → { available: ["s2idle", "deep"], inUse: "deep" }
    function parseModes(text: string): var {
        const words = String(text).trim().split(/\s+/).filter(w => w !== "");
        const inUse = words.find(w => w.startsWith("[")) ?? "";
        return { available: words.map(w => w.replace(/[\[\]]/g, "")), inUse: inUse.replace(/[\[\]]/g, "") };
    }
    readonly property var sleepModes: sleepFixed
        ? { available: Array.isArray(sleepFixture.modes) ? sleepFixture.modes : [], inUse: String(sleepFixture.inUse ?? "") }
        : parseModes(memSleep.loaded ? memSleep.text() : "")
    FileView {
        id: memSleep
        path: "/sys/power/mem_sleep"
        printErrors: false
    }
    // deep exists and isn't the mode in use (FR-049)
    readonly property bool deepOffer: sleepModes.available.includes("deep") && sleepModes.inUse !== "deep"
    // The command offered to copy, never run (R9, D6). Undo: remove the file.
    readonly property string deepCommand: "sudo mkdir -p /etc/systemd/sleep.conf.d && printf '[Sleep]\\nMemorySleepMode=deep\\n' | sudo tee /etc/systemd/sleep.conf.d/10-deep.conf"
    // µs of the last hardware sleep, only where the kernel measures it (B12); null otherwise.
    readonly property var lastHwSleep: sleepFixed
        ? (sleepFixture.lastHwSleep ?? null)
        : (hwSleep.loaded && String(hwSleep.text()).trim() !== "" ? Number(String(hwSleep.text()).trim()) : null)
    FileView {
        id: hwSleep
        path: "/sys/power/suspend_stats/last_hw_sleep"
        printErrors: false
    }

    // Lid closed's card rows, before NOW (FR-046, FR-049): the two cases, the sleep mode, the last sleep.
    function metaOf(): var {
        const P = Strings.settings.power;
        const rows = [
            { label: P.withScreen, value: personBind ? P.lidActions.personConfig : P.lidActions.turnOff },
            { label: P.withoutScreen, value: personBind ? P.lidActions.personConfig : P.lidActions[actionOfRule(String(Logind.rule?.lid ?? "suspend"))] }
        ];
        if (sleepModes.inUse !== "")
            rows.push({ label: P.sleepMode, value: String(P.sleepModeNames[sleepModes.inUse] ?? sleepModes.inUse) });
        if (lastHwSleep !== null)
            rows.push({ label: P.lastSleep, value: `${Math.round(Number(lastHwSleep) / 1e6)} s` });
        return rows;
    }
    // The card's note: the machine stays awake (FR-047), or deep is there and not in use (FR-049).
    function note(): string {
        if (!hasLid)
            return "";
        if (staysAwake)
            return Strings.settings.power.staysAwake;
        return deepOffer ? Strings.settings.power.deepOffer : "";
    }
    // Enter on the row copies the command (front C); it is never run.
    function copyDeepCommand(): void {
        console.info("lid: copyDeepCommand is front C's");
    }

    // The lid was closed without another screen and the machine didn't sleep (FR-052; front C).
    signal didNotSleep(string who, string why)
    readonly property var didNotSleepFixture: sleepFixed ? (sleepFixture.didNotSleep ?? null) : null

    function dump(): var {
        return {
            hasLid: hasLid,
            closed: Logind.lidClosed,
            otherScreenOn: otherScreenOn,
            personBind: personBind,
            action: action,
            rule: Logind.rule,
            staysAwake: staysAwake,
            compositor: Compositor.lidState,
            fixture: lidFixed
        };
    }
    function sleepDump(): var {
        return {
            modes: sleepModes.available,
            inUse: sleepModes.inUse,
            deepOffer: deepOffer,
            lastHwSleep: lastHwSleep,
            sleepCount: Logind.sleepCount,
            didNotSleep: didNotSleepFixture,
            fixture: sleepFixed
        };
    }
}
