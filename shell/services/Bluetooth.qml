pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as QB
import Quickshell.Io
import "../strings"

// spec 020 (contracts/bluetooth-service.md): Bluetooth as SYSTEM › Bluetooth shows it. The interface
// below is frozen by front 0; front B fills the real back-end (Quickshell.Bluetooth + a pairing agent)
// behind it and keeps the fixture path working. With the "bluetooth" fixture domain everything here is
// the fixture, and the actions play out in memory (pairing with a code, connecting, …).
Singleton {
    id: root

    // --- state (read-only for the UI) ------------------------------------------------------------
    readonly property bool fixture: Fixtures.has("bluetooth")
    readonly property bool available: fixture ? f.available !== false : real.available
    readonly property string reason: fixture ? String(f.reason ?? "") : real.reason
    readonly property bool present: fixture ? f.present !== false : real.present
    readonly property bool blocked: fixture ? f.blocked === true : real.blocked
    readonly property bool enabled: fixture ? (mem.enabled ?? f.enabled !== false) : real.enabled
    readonly property bool discovering: fixture ? (mem.discovering ?? f.discovering === true) : real.discovering
    // [{ id (address), name, kind, paired, connected, state, battery (-1: not told) }]
    //   kind: keyboard | mouse | headset | audio | phone | gamepad | other
    //   state: "idle" | "connecting" | "pairing" | "connected"; sorted: connected, paired, then name.
    //   While not discovering, only the paired ones.
    readonly property var devices: enabled && present && available
        ? sorted((fixture ? fixtureDevices : real.devices).filter(d => d.paired || discovering)) : []
    // A pairing that needs the person, or null: { id, name, kind: "confirm" | "pin", passkey }
    // ("ask" in mem: a confirmed or cancelled request stays answered; `mem.ask ?? f.ask` brought the
    // fixture's back, and the dialog never closed: check-020 base, front B.)
    readonly property var ask: fixture ? ("ask" in mem ? mem.ask : f.ask ?? null) : real.ask

    signal failed(string id, string why)

    // --- actions ----------------------------------------------------------------------------------
    function setEnabled(on: bool): void {
        if (fixture)
            remember({ enabled: on, discovering: on ? root.discovering : false });
        else
            real.setEnabled(on);
    }
    // Searching for new devices; the page stops it when it leaves (front B).
    function setDiscovering(on: bool): void {
        if (fixture)
            remember({ discovering: on });
        else
            real.setDiscovering(on);
    }
    // Airplane mode (Network.setAirplane): off with it, back on when it ends if it was on.
    property bool wasOn: false
    function setAirplane(on: bool): void {
        if (on) {
            wasOn = enabled;
            setEnabled(false);
        } else if (wasOn)
            setEnabled(true);
    }
    function pair(id: string): void {
        if (!fixture) {
            real.pair(id);
            return;
        }
        const d = fixtureDevices.find(x => x.id === id);
        if (!d)
            return;
        patchDev(id, { state: "pairing" });
        const how = String(f.pairAsk ?? "confirm");
        if (how === "none")
            finishPair(id);
        else
            remember({ ask: { id: id, name: d.name, kind: how, passkey: how === "confirm" ? "482 913" : "" } });
    }
    function confirmPasskey(id: string, accept: bool): void {
        if (!fixture) {
            real.confirmPasskey(id, accept);
            return;
        }
        remember({ ask: null });
        if (accept)
            finishPair(id);
        else
            patchDev(id, { state: "idle" });
    }
    function submitPin(id: string, pin: string): void {
        if (!fixture) {
            real.submitPin(id, pin);
            return;
        }
        remember({ ask: null });
        finishPair(id);
    }
    function cancelPair(id: string): void {
        if (!fixture) {
            real.cancelPair(id);
            return;
        }
        remember({ ask: null });
        patchDev(id, { state: "idle" });
    }
    function connectTo(id: string): void {
        if (!fixture) {
            real.connectTo(id);
            return;
        }
        patchDev(id, { state: "connecting" });
        pendingId = id;
        settle.restart();
    }
    function disconnectFrom(id: string): void {
        if (fixture)
            patchDev(id, { state: "idle", connected: false });
        else
            real.disconnectFrom(id);
    }
    function forget(id: string): void {
        if (fixture)
            patchDev(id, { state: "idle", connected: false, paired: false });
        else
            real.forget(id);
    }

    function sorted(list: var): var {
        return list.slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name));
    }

    // --- fixture ----------------------------------------------------------------------------------
    readonly property var f: fixture ? (Fixtures.get("bluetooth") ?? ({})) : ({})
    property var mem: ({})
    property var devMem: ({})
    property string pendingId: ""
    readonly property var fixtureDevices: (Array.isArray(f.devices) ? f.devices : []).map(d => {
        const id = String(d.id ?? d.name);
        const base = {
            id: id,
            name: String(d.name ?? id),
            kind: String(d.kind ?? "other"),
            paired: d.paired === true,
            connected: d.connected === true,
            state: String(d.state ?? (d.connected === true ? "connected" : "idle")),
            battery: Number(d.battery ?? -1)
        };
        return Object.assign(base, devMem[id] ?? {});
    })
    function remember(o: var): void {
        mem = Object.assign({}, mem, o);
    }
    function patchDev(id: string, o: var): void {
        devMem = Object.assign({}, devMem, { [id]: Object.assign({}, devMem[id] ?? {}, o) });
    }
    function finishPair(id: string): void {
        patchDev(id, { state: "connecting", paired: true });
        pendingId = id;
        settle.restart();
    }
    Timer {
        id: settle
        interval: 900
        onTriggered: root.patchDev(root.pendingId, { state: "connected", connected: true })
    }
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            settle.stop();
            root.mem = {};
            root.devMem = {};
        }
    }

    // --- real back-end: front B (contracts/bluetooth-service.md) -----------------------------------
    // Quickshell.Bluetooth (bluez over D-Bus) for the adapter and the devices; what it lacks comes from
    // two small processes: a probe of whether bluez is on the system bus at all (no adapter and no
    // service look the same to Quickshell), and the pairing agent (`bluetoothctl`, see `agent` below).
    // Additions to the frozen interface (front B, noted in the contract): `watching` (written by the
    // pane: SYSTEM › Bluetooth is on screen), `agentReady`, the device state "disconnecting" and the
    // ask kinds "passkey" (typed digits), "display" (a code to type on the device) and "authorize"
    // (a yes/no with no code).
    property bool watching: false
    readonly property bool agentReady: real.agentOn

    QtObject {
        id: real
        // Quickshell's bluez client is first touched only once bluez is on the bus: made without it,
        // it logs a WARN (no object manager for org.bluez) and stays empty.
        readonly property var adapter: root.fixture || !seen ? null : QB.Bluetooth.defaultAdapter
        property bool bluez: true                     // org.bluez has an owner (busProbe)
        property bool seen: false                     // … and had one once
        readonly property bool available: bluez
        readonly property string reason: available ? "" : Strings.bluetooth.noService
        readonly property bool present: bluez && adapter !== null && !stale.includes(adapter.dbusPath)
        readonly property bool blocked: adapter !== null && adapter.state === QB.BluetoothAdapterState.Blocked
        readonly property bool enabled: adapter !== null && adapter.enabled
        readonly property bool discovering: adapter !== null && adapter.discovering
        readonly property var raw: adapter ? adapter.devices.values.filter(d => !stale.includes(d.dbusPath)) : []
        // Paths Quickshell still holds that the bluez now on the bus doesn't have: Quickshell keeps its
        // objects when bluez leaves the bus, so after bluez comes back (a restart, a dongle pulled
        // meanwhile) treeProbe lists what is really there and the rest is hidden.
        property var stale: []
        function checkStale(tree: string): void {
            const have = tree.split("\n").map(x => x.trim());
            if (!have.includes("/org/bluez")) {        // no answer (policy, bluez gone again): hide nothing
                stale = [];
                return;
            }
            const held = adapter ? [adapter.dbusPath].concat(adapter.devices.values.map(d => d.dbusPath)) : [];
            stale = held.filter(x => !have.includes(x));
        }
        readonly property var devices: raw.map(d => toDev(d))
        property var ask: null
        property bool agentOn: false                  // our agent is bluez's default one
        property bool hasCtl: true                    // bluetoothctl is installed (ctlProbe)
        property string pendingPair: ""
        property var lastState: ({})

        function kindOf(icon: string): string {
            if (/headset|headphone/.test(icon))
                return "headset";
            if (/audio|speaker/.test(icon))
                return "audio";
            if (/keyboard/.test(icon))
                return "keyboard";
            if (/mouse|tablet/.test(icon))
                return "mouse";
            if (/gaming|joystick/.test(icon))
                return "gamepad";
            if (/phone/.test(icon))
                return "phone";
            return "other";
        }
        function toDev(d: var): var {
            const st = d.state;
            const state = d.pairing ? "pairing"
                : st === QB.BluetoothDeviceState.Connecting ? "connecting"
                : st === QB.BluetoothDeviceState.Disconnecting ? "disconnecting"
                : d.connected ? "connected" : "idle";
            return {
                id: d.address,
                name: d.name !== "" ? d.name : d.address,
                kind: kindOf(d.icon ?? ""),
                paired: d.paired,
                connected: d.connected,
                state: state,
                battery: d.batteryAvailable ? Math.round(d.battery * 100) : -1
            };
        }
        function find(id: string): var {
            return raw.find(d => d.address === id) ?? null;
        }
        // A pairing we started ends: trusted (headsets come back on their own) and connected, as the
        // spec asks (US5: pairs and connects). A connection that falls back without connecting failed.
        onDevicesChanged: {
            const was = lastState;
            const now = {};
            for (const d of devices) {
                now[d.id] = d.state + (d.paired ? "+p" : "");
                const before = was[d.id] ?? "";
                if (d.id === pendingPair && !before.startsWith("pairing") && d.state === "pairing")
                    continue;
                if (d.id === pendingPair && before.startsWith("pairing") && d.state !== "pairing") {
                    pendingPair = "";
                    if (ask && ask.id === d.id)
                        ask = null;
                    if (d.paired)
                        Qt.callLater(real.afterPair, d.id);   // later: writing in here loops this binding
                    else
                        root.failed(d.id, "pair");
                } else if (before.startsWith("connecting") && d.state === "idle")
                    root.failed(d.id, "connect");
            }
            lastState = now;
        }
        function afterPair(id: string): void {
            const dev = find(id);
            if (!dev)
                return;
            dev.trusted = true;
            if (!dev.connected)
                dev.connect();
        }
        onAdapterChanged: if (!root.fixture) busProbe.running = true

        function setEnabled(on: bool): void {
            if (adapter)
                adapter.enabled = on;
        }
        function setDiscovering(on: bool): void {
            if (adapter && adapter.enabled && adapter.discovering !== on)
                adapter.discovering = on;
        }
        function pair(id: string): void {
            const d = find(id);
            if (!d)
                return;
            pendingPair = id;
            d.pair();
        }
        function confirmPasskey(id: string, accept: bool): void {
            const a = ask;
            ask = null;
            if (!a)
                return;
            if (a.kind === "display") {               // the code is typed on the device; nothing to say
                if (!accept)
                    cancelPair(id);
                return;
            }
            agent.write(accept ? "yes\n" : "no\n");
        }
        function submitPin(id: string, pin: string): void {
            ask = null;
            agent.write(pin.replace(/[\r\n]/g, "") + "\n");
        }
        function cancelPair(id: string): void {
            const a = ask;
            ask = null;
            if (a && (a.kind === "confirm" || a.kind === "authorize"))
                agent.write("no\n");
            const d = find(id);
            if (d && d.pairing)
                d.cancelPair();
        }
        function connectTo(id: string): void {
            find(id)?.connect();
        }
        function disconnectFrom(id: string): void {
            find(id)?.disconnect();
        }
        function forget(id: string): void {
            find(id)?.forget();
        }

        // bluetoothctl's lines (ANSI and prompts stripped by agentLine): the agent's requests.
        function onAgentText(t: string): void {
            let m;
            if (/Agent registered|Agent is already registered/.test(t))
                agent.write("default-agent\n");
            else if (/Default agent request successful/.test(t))
                agentOn = true;
            else if (/Agent unregistered|Agent released/.test(t))
                agentOn = false;
            else if ((m = /Confirm passkey (\d+)/.exec(t)))
                askFor("confirm", m[1].replace(/^(\d{3})(\d{3})$/, "$1 $2"));
            else if (/Accept pairing/.test(t))
                askFor("authorize", "");
            else if (/Enter PIN code/.test(t))
                askFor("pin", "");
            else if (/Enter passkey/.test(t))
                askFor("passkey", "");
            else if ((m = /\[agent\] (?:Passkey|PIN code): (\S+)/.exec(t)))
                askFor("display", m[1]);
            else if ((m = /Authorize service/.exec(t))) {
                // A paired device opening a profile (audio, input): yes; anyone else: no.
                const d = raw.find(x => x.paired && (x.pairing || x.connected || x.state === QB.BluetoothDeviceState.Connecting));
                agent.write(d ? "yes\n" : "no\n");
            } else if (/Request canceled/.test(t))
                ask = null;
        }
        function askFor(kind: string, code: string): void {
            const d = find(pendingPair) ?? raw.find(x => x.pairing) ?? null;
            ask = { id: d ? d.address : "", name: d ? (d.name || d.address) : Strings.bluetooth.aDevice, kind: kind, passkey: code };
        }
    }

    // The agent lives while SYSTEM › Bluetooth is on screen: it never stands in for the person's own
    // agent the rest of the time. bluetoothctl (bluez-utils) is
    // the agent: it registers org.bluez.Agent1 as KeyboardDisplay and asks for the default; its
    // prompts end without a newline, so the shell loop hands them over after 0.25 s of quiet. Both
    // setpriv: bluetoothctl ends with the bash that runs it, and that bash with the shell (no orphan
    // agent stays registered when the page closes or qs dies). Without
    // bluetoothctl, devices that pair with no code (most headsets) still pair.
    readonly property bool agentWanted: !fixture && real.hasCtl && real.present && real.enabled && watching
    // Leaving the page ends what it started: a pairing still going is cancelled by the pane, and its
    // bookkeeping goes (a Pair that failed before any update would keep it forever).
    onWatchingChanged: if (!watching) real.pendingPair = ""
    Process {
        id: agent
        running: root.agentWanted
        stdinEnabled: true
        command: ["setpriv", "--pdeathsig", "TERM", "bash", "-c",
            "setpriv --pdeathsig TERM stdbuf -o0 -e0 bluetoothctl --agent KeyboardDisplay 2>&1 | while :; do IFS= read -r -t 0.25 l; r=$?; "
            + "if [ $r -eq 0 ]; then printf '%s\\n' \"$l\"; elif [ $r -gt 128 ]; then [ -n \"$l\" ] && printf '%s\\n' \"$l\"; else exit 0; fi; done"]
        stdout: SplitParser {
            onRead: line => {
                const t = line.replace(/\x1b\[[0-9;?]*[ -\/]*[@-~]/g, "").replace(/[\x01\x02\r]/g, "");
                if (t.trim() !== "")
                    real.onAgentText(t);
            }
        }
        onRunningChanged: if (!running) {
            real.agentOn = false;
            real.ask = null;
        }
    }
    // Is bluez on the bus? (Without an adapter, Quickshell can't tell "no service" from "no adapter".)
    Process {
        id: busProbe
        running: !root.fixture
        command: ["busctl", "--system", "call", "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "NameHasOwner", "s", "org.bluez"]
        stdout: StdioCollector {
            onStreamFinished: {
                real.bluez = /true/.test(text);
                if (real.bluez)
                    real.seen = true;
            }
        }
    }
    // While the page shows, bluez coming and going: gdbus watches the name (Quickshell keeps the last
    // adapter and devices when bluez leaves the bus, so `available` is this, not Quickshell's lists).
    Process {
        id: ownerWatch
        running: !root.fixture && root.watching
        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.bluez"]
        environment: Product.plainEnv
        stdout: SplitParser {
            onRead: line => {
                if (/^The name org\.bluez does not have an owner/.test(line))
                    real.bluez = false;
                else if (/^The name org\.bluez is owned by/.test(line)) {
                    real.bluez = true;
                    real.seen = true;
                    treeProbe.running = true;
                }
            }
        }
    }
    Process {
        id: treeProbe
        command: ["busctl", "--system", "--list", "tree", "org.bluez"]
        environment: Product.plainEnv
        stdout: StdioCollector {
            onStreamFinished: real.checkStale(text)
        }
    }
    Process {
        id: ctlProbe
        running: !root.fixture
        command: ["sh", "-c", "command -v bluetoothctl >/dev/null && echo yes || echo no"]
        stdout: StdioCollector {
            onStreamFinished: real.hasCtl = text.trim() === "yes"
        }
    }
}
