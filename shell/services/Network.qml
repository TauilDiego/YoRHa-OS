pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "../strings"

// spec 020 (contracts/network-service.md): the network as SYSTEM › Network shows it. The interface
// below is frozen by front 0; front A fills the real back-end (Quickshell.Networking + nmcli) behind
// it and keeps the fixture path working. With the "network" fixture domain everything here is the
// fixture, and the actions play out in memory (connecting → connected, a wrong password, …).
Singleton {
    id: root

    // --- state (read-only for the UI) ------------------------------------------------------------
    readonly property bool fixture: Fixtures.has("network")
    readonly property bool available: fixture ? f.available !== false : real.available
    readonly property string reason: fixture ? String(f.reason ?? "") : real.reason
    readonly property bool wifiPresent: fixture ? f.wifiPresent !== false : real.wifiPresent
    // No Wi-Fi device, but the kernel sees a wireless card whose driver didn't come up (a failed probe,
    // missing firmware): not the same as a machine without Wi-Fi.
    readonly property bool wifiAdapterFailed: !wifiPresent && (fixture ? f.wifiAdapterFailed === true : real.adapterFailed)
    readonly property bool wifiBlocked: fixture ? f.wifiBlocked === true : real.wifiBlocked
    readonly property bool wifiEnabled: fixture ? (mem.wifiEnabled ?? f.wifiEnabled !== false) : real.wifiEnabled
    readonly property bool airplane: fixture ? (mem.airplane ?? f.airplane === true) : real.airplane
    readonly property bool scanning: fixture ? f.scanning === true : real.scanning
    // [{ id, ssid, signal 0–100, bars 0–4, secure, security, known, connected, state, ip }]
    //   state: "idle" | "connecting" | "connected" | "failed"; sorted: connected, known, then signal.
    readonly property var networks: wifiEnabled && wifiPresent && available ? sorted(fixture ? fixtureNetworks : real.networks) : []
    readonly property var current: networks.find(n => n.connected) ?? null
    // { present, cable, connected, ip, speed (Mb/s, 0 unknown), name }
    readonly property var wired: fixture ? Object.assign({ present: false, cable: false, connected: false, ip: "", speed: 0, name: "" }, f.wired ?? {}) : real.wired
    // A secret asked on screen, or null: { id, ssid, reason: "" | "wrong" | "short" }
    readonly property var ask: fixture ? mem.ask ?? f.ask ?? null : real.ask

    signal failed(string id, string why)

    // --- actions ----------------------------------------------------------------------------------
    function setWifi(on: bool): void {
        if (fixture)
            remember({ wifiEnabled: on });
        else
            real.setWifi(on);
    }
    // Airplane mode: Wi-Fi and Bluetooth off together (rfkill); off gives back what was on.
    // Bluetooth goes first, so the state it remembers (Bluetooth.wasOn) is saved with Wi-Fi's; asking
    // twice for the same mode changes nothing (a second "on" would remember both radios as off).
    function setAirplane(on: bool): void {
        if (on === airplane)
            return;
        Bluetooth.setAirplane(on);
        if (fixture)
            remember(on ? { airplane: true, wifiWas: wifiEnabled, wifiEnabled: false } : { airplane: false, wifiEnabled: mem.wifiWas ?? true });
        else
            real.setAirplane(on);
    }
    function scan(): void {
        if (!fixture)
            real.scan();
    }
    // Connects to a network; a secured one not saved asks for its password (ask).
    function connectTo(id: string): void {
        if (!fixture) {
            real.connectTo(id);
            return;
        }
        const n = fixtureNetworks.find(x => x.id === id);
        if (!n)
            return;
        if (n.secure && !n.known)
            remember({ ask: { id: id, ssid: n.ssid, reason: "" } });
        else
            startConnect(id);
    }
    function submitSecret(id: string, secret: string): void {
        if (!fixture) {
            real.submitSecret(id, secret);
            return;
        }
        const n = fixtureNetworks.find(x => x.id === id);
        if (!n)
            return;
        if (secret.length < 8) {
            remember({ ask: { id: id, ssid: n.ssid, reason: "short" } });
            return;
        }
        const wrong = f.wrongSecret === true || f.wrongSecret === n.ssid;
        remember({ ask: null });
        startConnect(id, wrong);
    }
    function cancelSecret(): void {
        if (fixture)
            remember({ ask: null });
        else
            real.cancelSecret();
    }
    function disconnectFrom(id: string): void {
        if (fixture)
            patchNet(id, { connected: false, state: "idle", ip: "" });
        else
            real.disconnectFrom(id);
    }
    function forget(id: string): void {
        if (fixture)
            patchNet(id, { connected: false, known: false, state: "idle", ip: "" });
        else
            real.forget(id);
    }

    // --- helpers ----------------------------------------------------------------------------------
    function barsOf(signal: int): int {
        return signal <= 0 ? 0 : signal < 25 ? 1 : signal < 50 ? 2 : signal < 75 ? 3 : 4;
    }
    function sorted(list: var): var {
        return list.slice().sort((a, b) => (b.connected - a.connected) || ((b.state === "connecting") - (a.state === "connecting"))
            || (b.known - a.known) || (b.signal - a.signal) || a.ssid.localeCompare(b.ssid));
    }

    // --- fixture ----------------------------------------------------------------------------------
    readonly property var f: fixture ? (Fixtures.get("network") ?? ({})) : ({})
    property var mem: ({})                        // what the actions changed, over the fixture
    property var netMem: ({})                     // id → fields changed by the actions
    readonly property var fixtureNetworks: (Array.isArray(f.networks) ? f.networks : []).map(n => {
        const id = String(n.id ?? n.ssid);
        const base = {
            id: id,
            ssid: String(n.ssid ?? id),
            signal: Number(n.signal ?? 0),
            bars: barsOf(Number(n.signal ?? 0)),
            secure: (n.security ?? "WPA2") !== "Open",
            security: String(n.security ?? "WPA2"),
            known: n.known === true,
            connected: n.connected === true,
            state: String(n.state ?? (n.connected === true ? "connected" : "idle")),
            ip: String(n.ip ?? "")
        };
        return Object.assign(base, netMem[id] ?? {});
    })
    function remember(o: var): void {
        mem = Object.assign({}, mem, o);
    }
    function patchNet(id: string, o: var): void {
        netMem = Object.assign({}, netMem, { [id]: Object.assign({}, netMem[id] ?? {}, o) });
    }
    property string connectingId: ""
    property bool connectingWrong: false
    function startConnect(id: string, wrong: bool): void {
        for (const n of fixtureNetworks)
            if (n.connected && n.id !== id)
                patchNet(n.id, { connected: false, state: "idle", ip: "" });
        patchNet(id, { state: "connecting" });
        connectingId = id;
        connectingWrong = wrong === true;
        settle.restart();
    }
    Timer {
        id: settle
        interval: 900
        onTriggered: {
            const id = root.connectingId;
            const n = root.fixtureNetworks.find(x => x.id === id);
            if (!n)
                return;
            if (root.connectingWrong) {
                root.patchNet(id, { state: "idle" });
                root.remember({ ask: { id: id, ssid: n.ssid, reason: "wrong" } });
                root.failed(id, "wrong");
            } else
                root.patchNet(id, { state: "connected", connected: true, known: true, ip: "192.168.0.23" });
        }
    }
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            settle.stop();
            root.mem = {};
            root.netMem = {};
        }
    }

    // --- real back-end: front A (contracts/network-service.md) -------------------------------------
    // Quickshell.Networking (NetworkManager over D-Bus) gives the devices, the networks, their signal,
    // security, saved/connected state, connect / connect with a password / disconnect / forget, the
    // failure reasons and the cable's link and speed. What it doesn't have comes from a small probe
    // (sh, run only while SYSTEM › Network is on screen, and after an action): whether NetworkManager owns
    // its bus name (busctl), the addresses (ip), the cables without NetworkManager (/sys/class/net) and
    // rfkill (airplane mode, the hardware switch). Airplane mode itself is `rfkill block|unblock wlan`
    // (`nmcli radio wifi` if rfkill refuses).
    // Networking is only touched once NetworkManager is on the bus: touched without it, Quickshell logs a
    // critical line and keeps no back-end for the rest of the session (qml.cpp, 0.3.2).
    QtObject {
        id: real
        property bool nmUp: false                 // NetworkManager owns its bus name (probe)
        property var sysIfs: []                   // [{ name, kind: "wired"|"wifi", carrier, speed, ip }]
        property var rf: []                       // [{ type, soft, hard }] from rfkill
        property bool adapterFailed: false        // a wireless PCI card without a driver or interface
        property bool probed: false
        readonly property bool watching: SettingsModel.watching === "network"

        readonly property var devs: nmUp ? Networking.devices.values : []
        readonly property var wifiDevs: devs.filter(d => d.type === DeviceType.Wifi)
        // The managed Wi-Fi device (a radio NetworkManager leaves alone, e.g. one serving an access
        // point, isn't the person's Wi-Fi).
        readonly property var wifiDev: wifiDevs.find(d => d.nmManaged) ?? null
        readonly property var wiredDevs: devs.filter(d => d.type === DeviceType.Wired)
        readonly property var wiredDev: wiredDevs.find(d => d.hasLink) ?? wiredDevs[0] ?? null
        readonly property var wlanRf: rf.filter(r => r.type === "wlan")
        readonly property bool softBlocked: wlanRf.length > 0 && wlanRf.every(r => r.soft)
        // Airplane mode is the shell's own flag (NetworkManager soft-blocks the radio by rfkill whenever
        // Wi-Fi is turned off, so rfkill alone can't tell the two apart), kept in the state folder
        // (network.json) with the Wi-Fi state to give back. It holds only while the radio is still
        // blocked: unblocked from outside, airplane mode is over.
        property bool airMem: false
        property bool wifiWas: true               // Wi-Fi before airplane mode (given back after it)
        property real airSince: 0
        function saveAir(): void {
            airFile.setText(JSON.stringify({ airplane: airMem, wifiWas: wifiWas, btWas: Bluetooth.wasOn }) + "\n");
        }

        readonly property bool available: nmUp
        readonly property string reason: nmUp ? "" : Strings.network.noService
        readonly property bool wifiPresent: wifiDev !== null
        readonly property bool wifiBlocked: nmUp && (!Networking.wifiHardwareEnabled || wlanRf.some(r => r.hard))
        readonly property bool wifiEnabled: nmUp && Networking.wifiEnabled && !softBlocked
        readonly property bool airplane: airMem && (wlanRf.length === 0 || softBlocked)
        property bool scanning: false
        property var failedIds: ({})              // ssid → true after a failure that isn't a password
        readonly property string wifiIp: ipOf(wifiDev?.name ?? "")
        readonly property var nets: wifiDev ? wifiDev.networks.values : []
        readonly property var networks: nets.filter(n => n.name !== "").map(n => {
            const signal = Math.round(Math.max(0, Math.min(1, n.signalStrength)) * 100);
            const st = n.state === ConnectionState.Connecting ? "connecting"
                : n.connected ? "connected" : failedIds[n.name] ? "failed" : "idle";
            return {
                id: n.name,
                ssid: n.name,
                signal: signal,
                bars: root.barsOf(signal),
                secure: !openTypes.includes(n.security),
                security: securityName(n.security),
                enterprise: eapTypes.includes(n.security),
                known: n.known,
                connected: n.connected,
                state: st,
                ip: n.connected ? wifiIp : ""
            };
        })
        readonly property var wired: {
            const d = wiredDev;
            if (d) {
                // spec 021 (front A, probe E1): Networking doesn't tell a cable pulled out (hasLink keeps its value),
                // so the kernel's carrier, read by the probe on every link event (linkWatch), wins when known.
                const k = sysIfs.find(x => x.name === d.name);
                const cable = k ? k.carrier : d.hasLink;
                return { present: true, cable: cable, connected: d.connected && cable, ip: ipOf(d.name), speed: Math.max(0, d.linkSpeed), name: d.name };
            }
            // Without NetworkManager (or a cable it doesn't list): the kernel's view of the wired cards.
            const w = sysIfs.filter(x => x.kind === "wired");
            const c = w.find(x => x.carrier) ?? w[0];
            if (!c)
                return { present: false, cable: false, connected: false, ip: "", speed: 0, name: "" };
            return { present: true, cable: c.carrier, connected: c.ip !== "", ip: c.ip, speed: Math.max(0, c.speed), name: c.name };
        }
        property var ask: null
        property var attempt: null                // { id, wasKnown }: a password sent, not settled yet

        readonly property var openTypes: [WifiSecurityType.Open, WifiSecurityType.Owe]
        readonly property var eapTypes: [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Leap, WifiSecurityType.DynamicWep]
        function securityName(t: int): string {
            switch (t) {
            case WifiSecurityType.Sae:
                return "WPA3";
            case WifiSecurityType.Wpa3SuiteB192:
                return "WPA3 Enterprise";
            case WifiSecurityType.Wpa2Psk:
                return "WPA2";
            case WifiSecurityType.Wpa2Eap:
                return "WPA2 Enterprise";
            case WifiSecurityType.WpaPsk:
                return "WPA";
            case WifiSecurityType.WpaEap:
                return "WPA Enterprise";
            case WifiSecurityType.StaticWep:
            case WifiSecurityType.DynamicWep:
                return "WEP";
            case WifiSecurityType.Leap:
                return "LEAP";
            case WifiSecurityType.Owe:
                return "OWE";
            case WifiSecurityType.Open:
                return "Open";
            }
            return "WPA2";
        }
        function ipOf(name: string): string {
            return sysIfs.find(x => x.name === name)?.ip ?? "";
        }
        function netOf(id: string): var {
            return nets.find(n => n.name === id) ?? null;
        }
        function clearFailed(id: string): void {
            if (failedIds[id]) {
                const m = Object.assign({}, failedIds);
                delete m[id];
                failedIds = m;
            }
        }

        function setWifi(on: bool): void {
            if (!nmUp)
                return;
            if (on && softBlocked) {
                if (airMem) {
                    airMem = false;
                    saveAir();
                }
                rfkillRun(["rfkill", "unblock", "wlan"], () => Networking.wifiEnabled = true);
                return;
            }
            Networking.wifiEnabled = on;
            probeSoon();
        }
        function setAirplane(on: bool): void {
            if (on === airplane)
                return;
            if (on) {
                wifiWas = nmUp && Networking.wifiEnabled && !softBlocked;
                airMem = true;
                airSince = Date.now();
                saveAir();
                rfkillRun(["rfkill", "block", "wlan"], null);
            } else {
                airMem = false;
                saveAir();
                const back = wifiWas;
                rfkillRun(["rfkill", "unblock", "wlan"], () => {
                    if (nmUp)
                        Networking.wifiEnabled = back;
                });
            }
        }
        function scan(): void {
            probeSoon();
            if (!wifiDev || !wifiEnabled)
                return;
            scanning = true;
            scanTimer.restart();
        }
        function connectTo(id: string): void {
            const n = netOf(id);
            if (!n)
                return;
            clearFailed(id);
            const open = openTypes.includes(n.security);
            if (eapTypes.includes(n.security) && !n.known) {
                markFailed(id);
                root.failed(id, "enterprise");
                return;
            }
            if (!open && !n.known) {
                ask = { id: id, ssid: id, reason: "" };
                return;
            }
            attempt = { id: id, wasKnown: n.known, psk: false };
            n.connect();
        }
        function submitSecret(id: string, secret: string): void {
            const n = netOf(id);
            if (!n) {
                ask = null;
                return;
            }
            if (secret.length < 8 || secret.length > 64) {
                ask = { id: id, ssid: id, reason: "short" };
                return;
            }
            ask = null;
            clearFailed(id);
            attempt = { id: id, wasKnown: n.known, psk: true };
            n.connectWithPsk(secret);
            attemptTimer.restart();
        }
        function cancelSecret(): void {
            ask = null;
        }
        function disconnectFrom(id: string): void {
            netOf(id)?.disconnect();
        }
        function forget(id: string): void {
            clearFailed(id);
            netOf(id)?.forget();
        }
        function markFailed(id: string): void {
            failedIds = Object.assign({}, failedIds, { [id]: true });
        }
        // A network's connectionFailed (Instantiator below). A password that didn't work (NoSecrets: the
        // supplicant asked again and no agent answers; or the 4-way handshake failing/timing out) asks
        // again with the reason; the profile the try created is removed, so the network isn't "Saved"
        // with a wrong password. A known network whose password stopped working asks too.
        function onFailed(id: string, why: int): void {
            const a = attempt;
            const pw = why === ConnectionFailReason.NoSecrets || why === ConnectionFailReason.WifiClientFailed
                || why === ConnectionFailReason.WifiAuthTimeout
                || (why === ConnectionFailReason.WifiClientDisconnected && a?.id === id && a.psk);
            const n = netOf(id);
            if (a?.id === id)
                attempt = null;
            attemptTimer.stop();
            if (pw && n && !openTypes.includes(n.security) && (a?.id === id || n.known)) {
                if (a?.id === id && a.psk && !a.wasKnown)
                    n.forget();
                ask = { id: id, ssid: id, reason: "wrong" };
                root.failed(id, "wrong");
                return;
            }
            markFailed(id);
            root.failed(id, ConnectionFailReason.toString(why));
        }

        // --- probe ----------------------------------------------------------------------------------
        function probeSoon(): void {
            probeDelay.restart();
        }
        function parseProbe(text: string): void {
            let up = false;
            const ifs = [];
            const rfs = [];
            let failed = false;
            for (const line of text.split("\n")) {
                const f = line.trim().split(/\s+/);
                if (f[0] === "nm")
                    up = f[1] === "1";
                else if (f[0] === "if" && f.length >= 6)
                    ifs.push({ name: f[1], kind: f[2], carrier: f[3] === "1", speed: Number(f[4]) || 0, ip: f[5] === "-" ? "" : f[5] });
                else if (f[0] === "rf" && f.length >= 4)
                    rfs.push({ type: f[1], soft: f[2] === "blocked", hard: f[3] === "blocked" });
                else if (f[0] === "wa" && f.length >= 3 && f[2] !== "ok")
                    failed = true;
            }
            if (failed !== adapterFailed)
                adapterFailed = failed;
            if (JSON.stringify(ifs) !== JSON.stringify(sysIfs))
                sysIfs = ifs;
            if (JSON.stringify(rfs) !== JSON.stringify(rf))
                rf = rfs;
            // The radio unblocked from outside (another tool, a key): airplane mode is over.
            if (airMem && wlanRf.length > 0 && !softBlocked && !rfkillProc.running && Date.now() - airSince > 3000) {
                airMem = false;
                saveAir();
            }
            if (up !== nmUp)
                nmUp = up;
            probed = true;
        }
        property var afterRfkill: null
        property var rfkillCmd: []
        function rfkillRun(cmd: var, then: var): void {
            afterRfkill = then;
            rfkillCmd = cmd;
            rfkillProc.command = cmd;
            rfkillProc.running = true;
        }
    }
    Process {
        id: probeProc
        command: ["sh", "-c", root.probeScript]
        environment: Product.plainEnv
        stdout: StdioCollector {
            onStreamFinished: real.parseProbe(text)
        }
    }
    readonly property string probeScript: "nm=0; busctl --system --no-pager call org.freedesktop.DBus /org/freedesktop/DBus "
        + "org.freedesktop.DBus NameHasOwner s org.freedesktop.NetworkManager 2>/dev/null | grep -q true && nm=1; echo \"nm $nm\"; "
        + "for d in /sys/class/net/*; do n=${d##*/}; [ -e \"$d/device\" ] || continue; t=wired; "
        + "{ [ -d \"$d/wireless\" ] || [ -e \"$d/phy80211\" ]; } && t=wifi; "
        + "c=$(cat \"$d/carrier\" 2>/dev/null || echo 0); s=$(cat \"$d/speed\" 2>/dev/null || echo 0); "
        + "a=$(ip -4 -o addr show dev \"$n\" 2>/dev/null | awk '{ sub(/\\/.*/, \"\", $4); print $4; exit }'); "
        + "echo \"if $n $t ${c:-0} ${s:-0} ${a:--}\"; done; "
        + "rfkill -rn -o TYPE,SOFT,HARD 2>/dev/null | sed 's/^/rf /'; "
        + "R=" + sysRoot + "; " + adapterScript + "; true"
    // Wireless network controllers on PCI (class 0x0280xx): "wa <address> ok|nodriver|noif", the card
    // with no driver bound, or bound but with no wireless interface (the driver failed after binding).
    // Reads only sysfs under $R; sysRoot is a property so a test can point it at a fake tree.
    readonly property string sysRoot: "/sys"
    readonly property string adapterScript: "for p in \"$R\"/bus/pci/devices/*; do "
        + "case $(cat \"$p/class\" 2>/dev/null) in 0x0280*) s=ok; "
        + "if [ ! -e \"$p/driver\" ]; then s=nodriver; else w=0; "
        + "for x in \"$p\"/net/*; do { [ -d \"$x/wireless\" ] || [ -e \"$x/phy80211\" ]; } && w=1; done; "
        + "[ $w = 1 ] || s=noif; fi; echo \"wa ${p##*/} $s\";; esac; done"
    function probe(): void {
        if (fixture || probeProc.running)
            return;
        probeProc.running = true;
    }
    Timer {
        id: probeDelay
        interval: 400
        onTriggered: root.probe()
    }
    // While SYSTEM › Network is on screen: every 2 s (addresses, cables, rfkill, NetworkManager up/down).
    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: !root.fixture && real.watching
        onTriggered: root.probe()
    }
    // spec 021 (front A, probe E1, research R5): the bar's network icon with SYSTEM › Network closed. Networking tells
    // Wi-Fi, rfkill and NetworkManager going and coming, but not a cable pulled out or plugged in, so an event watcher
    // (`ip monitor link`, asleep until a link changes; no polling) runs the probe soon after each link event.
    // setpriv (util-linux) ends it with the shell, even on a kill -9, as Logind's monitors: an orphan kept the
    // supervisor's lock (fd 9, inherited through qs) and `yorha shell start` then saw "already running" (junction).
    Process {
        id: linkWatch
        command: ["setpriv", "--pdeathsig", "TERM", "ip", "-o", "monitor", "link"]
        environment: Product.plainEnv
        running: !root.fixture
        stdout: SplitParser {
            onRead: real.probeSoon()
        }
    }
    Component.onCompleted: {
        if (fixture)
            return;
        try {
            const o = JSON.parse(airFile.text() || "{}");
            real.airMem = o.airplane === true;
            real.wifiWas = o.wifiWas !== false;
            // Bluetooth's state before airplane mode, so leaving it after a restart still gives it back.
            if (real.airMem)
                Bluetooth.wasOn = o.btWas === true;
        } catch (e) {}
        probe();
    }
    FileView {
        id: airFile
        path: Product.statePath("network.json")
        blockLoading: true
        printErrors: false                        // no file until airplane mode is used
        atomicWrites: true
    }
    Process {
        id: rfkillProc
        onExited: code => {
            if (code !== 0 && real.rfkillCmd[0] === "rfkill") {
                // rfkill refused (no access to /dev/rfkill): NetworkManager's own radio switch.
                const on = real.rfkillCmd[1] === "unblock";
                real.rfkillCmd = ["nmcli", "radio", "wifi", on ? "on" : "off"];
                rfkillProc.command = real.rfkillCmd;
                rfkillProc.running = true;
                return;
            }
            const then = real.afterRfkill;
            real.afterRfkill = null;
            if (then)
                then();
            real.probeSoon();
        }
    }
    Timer {
        id: scanTimer
        interval: 4000
        onTriggered: real.scanning = false
    }
    // A password sent and nothing heard back in 45 s: failed, not stuck on Connecting….
    Timer {
        id: attemptTimer
        interval: 45000
        onTriggered: {
            const a = real.attempt;
            if (!a)
                return;
            const n = real.netOf(a.id);
            if (n && !n.connected) {
                real.attempt = null;
                real.markFailed(a.id);
                root.failed(a.id, "timeout");
            }
        }
    }
    Instantiator {
        model: real.wifiDev ? real.wifiDev.networks : null
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(reason: int): void {
                real.onFailed(String(modelData.name), reason);
            }
            function onConnectedChanged(): void {
                if (modelData.connected && real.attempt?.id === String(modelData.name)) {
                    real.attempt = null;
                    attemptTimer.stop();
                    real.probeSoon();
                }
            }
        }
    }
    // The scanner runs only while the page is on screen with Wi-Fi on (Quickshell rate-limits it).
    Binding {
        target: real.wifiDev
        property: "scannerEnabled"
        value: real.watching && real.wifiEnabled
        when: real.wifiDev !== null
    }
}
