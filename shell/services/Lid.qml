pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../strings"

// spec 017 (contracts/servicos.md, research R8, R9): what closing the lid does now, and how the machine
// sleeps. Power › Lid closed (sys.power.lid, read only) shows it through SysPower.
//   * The lid itself is handled inside the compositor (018's yorha-displays.lua: the built-in screen off
//     with another screen on, back on opening), so it works with the shell down (FR-042). Here the shell
//     reads that side's state (Compositor.lidState, the adapter's lidSwitch) and explains it.
//   * Two things are active (plan §4): with the lid closed and no other screen on, if the machine hasn't
//     gone to sleep 5 s later and the system's rule for the lid is to suspend or hibernate, it asks for it
//     (FR-043: logind may think it's docked, with a screen connected but turned off in DISPLAYS); and when
//     the lid stayed closed with no other screen and the machine didn't sleep, a transmission says so, and
//     who held it (FR-052, logind's inhibitor list as POWER reads it).
//   * Sleep modes come from /sys/power/mem_sleep, the last hardware sleep from
//     /sys/power/suspend_stats/last_hw_sleep, only where the kernel has it (B12). The product never changes
//     the sleep mode (D6, FR-047): Enter on the row copies the deep sleep command, which it never runs.
//   * Under the "lid" and "sleep" fixtures nothing reaches the system: no suspend is asked (FR-071).
//   * Never sleep (amendment of 12.11, FR-082 to FR-084): Logind holds logind's lid handling, so closing the
//     lid with no other screen doesn't suspend; here the session locks (Lock.lock("lid")) and, once locked,
//     the built-in screen goes off (DPMS) and is kept off while the lid stays closed (FR-044: Hyprland turns
//     it on by itself on a key or motion, so a guard turns it off again within 1 s). No FR-043 request and no
//     FR-052 transmission then. With another screen on nothing changes (FR-042); with the person's lid bind,
//     the product does nothing on the lid (their bind runs, FR-083).
//   * Never sleep is safe in a bag (amendment of 12.11, FR-090): the lid is held only on AC power (Battery.onAC).
//     On battery, closing the lid follows the system's rule (it suspends); going on battery with the lid already
//     closed lets go of the hold and asks for the sleep within 5 s by FR-043's path (which asks logind once more
//     whether the lid is closed). And with the lid closed, Thermal reads the temperatures every 15 s: one over its
//     limit suspends, on AC too.
Singleton {
    id: root

    readonly property bool lidFixed: Fixtures.has("lid")
    readonly property var lidFixture: (lidFixed ? Fixtures.get("lid") : null) ?? {}     // never null (see Lock.fixture)
    readonly property bool sleepFixed: Fixtures.has("sleep")
    readonly property var sleepFixture: (sleepFixed ? Fixtures.get("sleep") : null) ?? {}     // never null (see Lock.fixture)

    // The compositor side's lid: { closed, offByLid, personBind, device, hasLid, inner, otherOn, … } or null.
    readonly property var comp: Compositor.supports("lidSwitch") ? Compositor.lidState : null
    // logind saw the lid close once (the person's own bind handles it, or the compositor side is missing).
    property bool logindSawLid: false
    Connections {
        target: Logind
        function onLidClosedChanged(): void {
            if (Logind.lidClosed)
                root.logindSawLid = true;
        }
    }

    // A lid switch in the compositor, a lid logind saw closing, or the fixture's.
    readonly property bool hasLid: lidFixed ? lidFixture.hasLid !== false : ((comp?.hasLid === true) || logindSawLid)
    readonly property bool personBind: lidFixed ? lidFixture.personBind === true : (comp?.personBind === true)
    // Closed (FR-089, fix of 12.11): logind's LidClosed, which logind reads from the switch itself, is the truth. The
    // compositor side's word (its own switch binds) can go stale: a switch event lost while the seat was off (the
    // owner's nvidia-suspend switches to VT 63 around every suspend, and an "open" while there never reaches
    // Hyprland) left it "closed" for hours with the lid open, and the shell asked for a suspend, or locked on every
    // unlock with Never sleep. That side still says which switch, the person's bind and the built-in screen; when its
    // closed disagrees with logind for a while, a line in the log, and logind wins.
    readonly property bool compSays: !!comp && !personBind && (comp.registered ?? []).length > 0
    readonly property bool compClosed: compSays && comp.closed === true
    readonly property bool closed: lidFixed ? lidFixture.closed === true : Logind.lidClosed
    readonly property bool disagree: !lidFixed && compSays && Logind.propsRead && compClosed !== Logind.lidClosed
    property int disagreements: 0
    onDisagreeChanged: disagree ? disagreeTimer.restart() : disagreeTimer.stop()
    Timer {
        id: disagreeTimer
        interval: 2000     // the two hear the same switch: apart for a moment on every change, never for 2 s
        onTriggered: {
            if (!root.disagree)
                return;
            root.disagreements++;
            console.info(`lid: the compositor side says ${root.compClosed ? "closed" : "open"}, logind says ${Logind.lidClosed ? "closed" : "open"}; following logind (FR-089)`);
        }
    }
    // Another screen on besides the built-in one, in the arrangement in effect (FR-041), as that side sees it.
    readonly property bool otherScreenOn: lidFixed ? lidFixture.otherScreenOn === true : (comp?.otherOn === true)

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
    readonly property string ruleLid: String(Logind.rule?.lid ?? "suspend")
    // Never sleep is on (FR-079): without another screen, closing the lid only locks (FR-084), on AC (FR-090).
    readonly property bool neverSleep: Settings.powerNeverSleep
    readonly property bool onAC: Battery.onAC
    // The mode holds the lid now: on, and on AC (FR-090). On battery the system's rule, as with the mode off.
    readonly property bool neverHolds: neverSleep && onAC
    // Why the lid is (or isn't) held: off, fixture, battery, refused, held, pending (asked, not in logind's list yet).
    readonly property string holdReason: !neverSleep ? "off" : Fixtures.active ? "fixture" : !onAC ? "battery"
        : Logind.lidHoldRefused !== "" ? "refused" : Logind.holdingLid ? "held" : "pending"
    readonly property string aloneAction: neverHolds ? "lockOnly" : actionOfRule(ruleLid)
    readonly property string action: personBind ? "personConfig" : otherScreenOn ? "turnOff" : aloneAction
    // The machine stays awake with the lid closed and no other screen (FR-047, FR-084).
    readonly property bool staysAwake: !personBind && ["lockOnly", "nothing"].includes(aloneAction)

    // --- FR-043: asking for the sleep that didn't come ---------------------------------------------------
    // Only when both of logind's rules that could apply (on battery and on external power) say to sleep:
    // the system's rule always wins (FR-047), so the product never puts to sleep a machine set to stay up.
    function sleepsBy(r: string): bool {
        return ["suspend", "hibernate"].includes(actionOfRule(r));
    }
    readonly property string ruleExternal: String(Logind.rule?.external ?? "")
    // On battery with a known power source (FR-090) only HandleLidSwitch applies, so only it is asked.
    readonly property bool canAsk: sleepsBy(ruleLid) && (ruleExternal === "" || sleepsBy(ruleExternal)
        || (!onAC && Battery.acSource !== "none"))
    // Closed, no other screen, the product's part on: the case where the machine should be going to sleep.
    readonly property bool aloneClosed: !lidFixed && !Fixtures.active && hasLid && closed && !otherScreenOn && !personBind
    property real aloneAt: 0
    property int aloneCount: -1
    property bool sleptWhileAlone: false
    property var lastAsk: null
    property var lastDidNotSleep: null
    // Never sleep was on at some moment of this closure: not sleeping was the point (no FR-052).
    property bool neverDuringClosure: false
    onAloneClosedChanged: {
        if (aloneClosed) {
            neverDuringClosure = neverHolds;
            aloneAt = Date.now();
            aloneCount = readCount();
            sleptWhileAlone = false;
            console.info(`lid: closed with no other screen (rule ${ruleLid}${ruleExternal !== "" ? ", on external power " + ruleExternal : ""}${neverSleep ? ", Never sleep on, " + (onAC ? "on AC" : "on battery") : ""}); sleep count ${aloneCount}`);
            if (!neverHolds) {
                askTimer.interval = askAfter;
                askTimer.restart();
            }
            return;
        }
        askTimer.stop();
        const ms = Date.now() - aloneAt;
        const count = readCount();
        const slept = sleptWhileAlone || (aloneCount >= 0 && count > aloneCount);
        console.info(`lid: ${closed ? "another screen came" : "opened"} after ${Math.round(ms / 1000)} s closed with no other screen; ${slept ? "the machine slept" : "it didn't sleep"} (count ${aloneCount} → ${count})`);
        // FR-052: it should have slept (the rule says so) and had the time to. Not with Never sleep (FR-082).
        if (!slept && canAsk && ms >= didNotSleepAfter && !neverDuringClosure && !neverHolds)
            whoHeld.start();
    }
    // A machine that sleeps goes within a couple of seconds (logind), or after the product asked (5 s).
    readonly property int askAfter: 5000
    // Off AC with the lid already closed (FR-090): sooner, so the machine is asleep within ~5 s of the cable leaving.
    readonly property int askOffACAfter: 2000
    readonly property int didNotSleepAfter: 10000
    Timer {
        id: askTimer
        interval: root.askAfter
        onTriggered: root.askForSleep()
    }
    Connections {
        target: Logind
        ignoreUnknownSignals: true
        function onPrepareForSleep(start: bool): void {
            if (start && root.aloneClosed) {
                root.sleptWhileAlone = true;
                askTimer.stop();
            }
        }
    }
    onNeverHoldsChanged: {
        if (neverHolds) {
            neverDuringClosure = neverDuringClosure || aloneClosed;
            askTimer.stop();
        } else if (aloneClosed) {
            // Turned off, or on battery now (FR-090), with the lid closed: the system's rule again (FR-086); Logind lets go
            // of the hold, and the request of FR-043 comes in 5 s if logind doesn't put it to sleep first.
            console.info(`lid: ${neverSleep ? "on battery with the lid closed and Never sleep on: the lid is let go; asking for the sleep in " + askOffACAfter / 1000 + " s if it doesn't come (FR-090)" : "Never sleep went off with the lid closed: the system's rule again"}`);
            aloneAt = Date.now();
            aloneCount = readCount();
            sleptWhileAlone = false;
            askTimer.interval = neverSleep ? askOffACAfter : askAfter;
            askTimer.restart();
        }
    }
    function askForSleep(): void {
        if (!aloneClosed || neverHolds)
            return;
        // FR-089: never with logind saying open (aloneClosed already follows it; this says so in the log).
        if (!Logind.lidClosed) {
            console.info("lid: logind says the lid is open: not asking (FR-089)");
            return;
        }
        // A timer late by much more than 5 s: the machine slept in between (timers stop with it).
        if (Date.now() - aloneAt > askAfter + 10000 || sleptWhileAlone || readCount() > aloneCount) {
            sleptWhileAlone = true;
            console.info("lid: the machine slept meanwhile; nothing to ask");
            return;
        }
        Session.refreshInhibitors();
        if (!canAsk) {
            console.info(`lid: still awake ${askTimer.interval / 1000} s after closing, but the rule for the lid is ${ruleLid}${ruleExternal !== "" ? "/" + ruleExternal : ""}: not asking (FR-047)`);
            return;
        }
        const verb = actionOfRule(ruleLid) === "hibernate" ? "hibernate" : "suspend";
        lastAsk = { at: Date.now(), verb: verb, rule: ruleLid, why: askTimer.interval === askOffACAfter ? "offAC" : "lid", exit: null };
        console.info(`lid: closed with no other screen and still awake after ${askTimer.interval / 1000} s; asking logind to ${verb} (FR-043)`);
        runAsk(verb);
    }
    function runAsk(verb: string): void {
        // logind asked once more right before (FR-089): a lid opened a moment ago never gets a suspend.
        sleepAsk.command = ["sh", "-c", 'busctl --system get-property org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager LidClosed | grep -qx "b true" || { echo "logind says the lid is open; not asked" >&2; exit 3; }; exec systemctl --no-ask-password "$1"', "sh", verb];
        sleepAsk.running = true;
    }
    // --- the thermal guard (FR-090) ------------------------------------------------------------------------
    // Too hot with the lid closed and Never sleep on (on AC; on battery the machine is already going to sleep): the
    // system is asked to suspend, whatever its rule for the lid (the mode is the product's), and a transmission says
    // why when the machine comes back. Not again while a request is running; after a wake, the next reading decides.
    property var lastThermal: null
    Connections {
        target: Thermal
        function onTooHot(s: var): void {
            root.askForHeat(s);
        }
    }
    function askForHeat(s: var): void {
        if (!aloneClosed || !neverSleep || sleepAsk.running)
            return;
        if (!Logind.lidClosed) {
            console.info("lid: too hot, but logind says the lid is open: not asking (FR-089)");
            return;
        }
        // One transmission per closure: a request that fails (another program blocks sleep) is asked again on the next
        // reading, quietly.
        const first = !lastThermal || lastThermal.at < aloneAt;
        lastThermal = { at: Date.now(), sensor: String(s.name), id: String(s.id), temp: s.temp, limit: s.limit };
        lastAsk = { at: Date.now(), verb: "suspend", rule: ruleLid, why: "thermal", exit: null };
        console.info(`lid: too hot with the lid closed: ${s.name} at ${Number(s.temp).toFixed(1)} °C (limit ${Number(s.limit).toFixed(1)} °C); asking logind to suspend (FR-090)`);
        if (first)
            NotifyStore.system(Product.pretty, Strings.lock.tooHot.arg(Math.round(Number(s.temp))), "normal", false);
        runAsk("suspend");
    }
    Process {
        id: sleepAsk
        environment: Product.plainEnv
        stderr: StdioCollector {
            id: sleepAskErr
        }
        onExited: code => {
            root.lastAsk = Object.assign({}, root.lastAsk ?? {}, { exit: code, error: String(sleepAskErr.text).trim() });
            console.info(`lid: systemctl ${root.lastAsk.verb} exited ${code}${code !== 0 ? ": " + String(sleepAskErr.text).trim() : ""}`);
        }
    }
    // /sys/power/suspend_stats/success, read now (blockLoading: the reload is synchronous).
    FileView {
        id: successFile
        path: "/sys/power/suspend_stats/success"
        blockLoading: true
        printErrors: false
    }
    function readCount(): int {
        successFile.reload();
        const n = Number(String(successFile.text() ?? "").trim());
        return isFinite(n) && String(successFile.text() ?? "").trim() !== "" ? n : -1;
    }
    // FR-052: who held it, from logind's inhibitor list (read again first).
    Timer {
        id: whoHeld
        interval: 600
        onTriggered: root.sayDidNotSleep()
        onRunningChanged: if (running) Session.refreshInhibitors()
    }
    function sayDidNotSleep(): void {
        const held = (Session.inhibitors ?? []).filter(i => i.mode === "block"
            && String(i.what).split(":").some(w => w === "sleep" || w === "handle-lid-switch")
            && String(i.who) !== "YoRHa-Shell");
        const who = held.length > 0 ? [...new Set(held.map(i => String(i.who)))].join(", ") : "logind";
        const why = held.map(i => String(i.why)).filter(w => w !== "").join("; ");
        lastDidNotSleep = { who: who, why: why, at: Date.now() };
        console.info(`lid: the computer didn't sleep with the lid closed; held by ${who}${why !== "" ? " (" + why + ")" : ""} (FR-052)`);
        NotifyStore.system(Product.pretty, Strings.lock.didNotSleep.arg(who), "normal", false);
        didNotSleep(who, why);
    }

    // The lid closes during the menu's triangles: the cut wins, the session locks now (edge case). Lock.lock("lid")
    // ends the entry at once (contracts/servicos.md); in any other state it changes nothing here.
    onClosedChanged: {
        if (closed && Lock.state === "entering") {
            console.info("lid: closed during the lock's triangles: the cut wins");
            Lock.lock("lid");
        }
    }

    // --- Never sleep on the lid (FR-082) ------------------------------------------------------------------
    readonly property bool lockOnLid: neverHolds && aloneClosed
    // The built-in screen: the compositor side's; without it, the only screen there is.
    function innerName(): string {
        const n = String(comp?.inner ?? "");
        if (n !== "")
            return n;
        const all = Quickshell.screens.map(x => String(x.name));
        return all.length === 1 ? all[0] : "";
    }
    // The screen this turned off and keeps off, or "".
    property string innerOff: ""
    property bool pendingInnerOff: false
    onLockOnLidChanged: {
        if (lockOnLid) {
            console.info("lid: closed with Never sleep on: locking, built-in off, no sleep");
            pendingInnerOff = true;
            if (Compositor.supports("sessionLock") && !(Lock.locked && Lock.confirmed)) {
                Lock.lock("lid");
                innerOffTimer.restart();     // if the lock never confirms, off anyway
            } else {
                turnInnerOff();
            }
            return;
        }
        pendingInnerOff = false;
        innerOffTimer.stop();
        const name = innerOff;
        innerOff = "";
        Idle.releaseOff();
        // Opened: the built-in screen back on, on the lock screen. Still closed (another screen came, or the mode went
        // off): stays off (FR-044; the compositor side or the system's rule take it from here).
        if (name !== "" && !closed) {
            const r = Compositor.setScreenPower(true, [name]);
            console.info(`lid: opened with Never sleep on: ${name} on (${r})`);
        }
    }
    function turnInnerOff(): void {
        pendingInnerOff = false;
        innerOffTimer.stop();
        if (!lockOnLid)
            return;
        const name = innerName();
        if (name === "") {
            console.info("lid: Never sleep: no built-in screen known to turn off");
            return;
        }
        Idle.keepOff(name);
        innerOff = name;
        const r = Compositor.setScreenPower(false, [name]);
        console.info(`lid: Never sleep: ${name} off (${r})`);
    }
    Timer {
        id: innerOffTimer
        interval: 1500
        onTriggered: if (root.pendingInnerOff) root.turnInnerOff()
    }
    Connections {
        target: Lock
        function onLockConfirmed(): void {
            if (root.pendingInnerOff)
                root.turnInnerOff();
        }
    }
    // The guard (FR-044): Hyprland turns a screen on by itself on a key or motion (yorha-shell.lua's dpms options),
    // and a wake turns everything on. While the built-in is kept off, its power is read every second and on each
    // motion, and it goes off again when it came on.
    Timer {
        id: innerGuard
        interval: 1000
        repeat: true
        running: root.innerOff !== ""
        onTriggered: Compositor.refreshScreenPower()
    }
    Connections {
        target: Idle
        function onMotion(): void {
            if (root.innerOff !== "")
                Compositor.refreshScreenPower();
        }
    }
    Connections {
        target: Compositor
        function onScreenPowerStatesChanged(): void {
            const n = root.innerOff;
            if (n === "" || Compositor.screenPowerStates[n] !== true)
                return;
            const r = Compositor.setScreenPower(false, [n]);
            console.info(`lid: Never sleep: ${n} came on under the closed lid; off again (${r})`);
        }
    }

    // --- sleep modes (FR-049 to FR-051) ------------------------------------------------------------------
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
            { label: P.withoutScreen, value: personBind ? P.lidActions.personConfig : aloneLabel() }
        ];
        if (sleepModes.inUse !== "")
            rows.push({ label: P.sleepMode, value: String(P.sleepModeNames[sleepModes.inUse] ?? sleepModes.inUse) });
        if (lastHwSleep !== null)
            rows.push({ label: P.lastSleep, value: `${Math.round(Number(lastHwSleep) / 1e6)} s` });
        return rows;
    }
    // What closing the lid with no other screen does, in words: with Never sleep on, where the power comes from says
    // (FR-090): "Lock only (on AC)", "Suspend (on battery)".
    function aloneLabel(): string {
        const P = Strings.settings.power;
        if (!neverSleep)
            return String(P.lidActions[aloneAction] ?? "");
        return onAC ? P.lockOnlyOnAC : P.onBattery.arg(String(P.lidActions[aloneAction] ?? ""));
    }
    // The value of the row (SysPower): the action, in the words of the card.
    function actionLabel(): string {
        const P = Strings.settings.power;
        if (personBind || otherScreenOn)
            return String(P.lidActions[action] ?? "");
        return aloneLabel();
    }
    // The card's note: just copied; the machine stays awake (FR-047); deep is there and not in use (FR-049).
    function note(): string {
        if (!hasLid)
            return "";
        if (copiedShown && deepOffer)
            return Strings.settings.power.deepCopied;
        if (neverSleep && Logind.lidHoldRefused !== "")
            return Strings.settings.power.lidHoldRefused;
        if (neverSleep && !personBind)
            return onAC ? Strings.settings.power.neverSleepNote : Strings.settings.power.neverSleepBattery;
        if (staysAwake)
            return Strings.settings.power.staysAwake;
        return deepOffer ? Strings.settings.power.deepOffer : "";
    }
    // Enter on the row (SysPower.activate): the deep sleep command goes to the clipboard; it is never run
    // (FR-049, US7.5). True when something was copied. The clipboard isn't the system FR-071 keeps fixtures
    // away from, so it works under a "sleep" fixture too (that's how the lab sees it: the VM sleeps deep).
    property bool copiedShown: false
    function copyDeepCommand(): bool {
        if (!hasLid || !deepOffer)
            return false;
        Quickshell.clipboardText = deepCommand;
        copiedShown = true;
        copiedTimer.restart();
        console.info("lid: the deep sleep command was copied (never run here)");
        return true;
    }
    Timer {
        id: copiedTimer
        interval: 6000
        onTriggered: root.copiedShown = false
    }

    // The lid was closed without another screen and the machine didn't sleep (FR-052).
    signal didNotSleep(string who, string why)
    readonly property var didNotSleepFixture: sleepFixed ? (sleepFixture.didNotSleep ?? null) : null
    // The fixture's transmission shows once, as the real one would on opening (US10).
    onDidNotSleepFixtureChanged: fixtureSay.restart()
    Timer {
        id: fixtureSay
        interval: 300
        onTriggered: {
            const d = root.didNotSleepFixture;
            if (d && d.who)
                NotifyStore.system(Product.pretty, Strings.lock.didNotSleep.arg(String(d.who)), "normal", false);
        }
    }
    Component.onCompleted: if (didNotSleepFixture) fixtureSay.restart()

    function dump(): var {
        return {
            hasLid: hasLid,
            closed: closed,
            otherScreenOn: otherScreenOn,
            personBind: personBind,
            action: action,
            rule: Logind.rule,
            staysAwake: staysAwake,
            neverSleep: { on: neverSleep, holding: Logind.holdingLid, refused: Logind.lidHoldRefused, lockOnLid: lockOnLid, innerOff: innerOff,
                          holds: neverHolds, lidHoldReason: holdReason },
            power: { onAC: onAC, source: Battery.acSource },
            thermal: Thermal.dump(),
            lastThermal: lastThermal,
            canAsk: canAsk,
            aloneClosed: aloneClosed,
            lastAsk: lastAsk,
            compositor: Compositor.lidState,
            logindClosed: Logind.lidClosed,
            logindRead: Logind.propsRead,
            compositorClosed: compClosed,
            disagree: disagree,
            disagreements: disagreements,
            fixture: lidFixed
        };
    }
    function sleepDump(): var {
        return {
            modes: sleepModes.available,
            inUse: sleepModes.inUse,
            deepOffer: deepOffer,
            deepCommand: deepOffer ? deepCommand : "",
            copied: copiedShown,
            lastHwSleep: lastHwSleep,
            sleepCount: Logind.sleepCount,
            didNotSleep: sleepFixed ? didNotSleepFixture : lastDidNotSleep,
            fixture: sleepFixed
        };
    }
}
