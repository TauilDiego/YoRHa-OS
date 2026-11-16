pragma Singleton

import QtQuick
import Quickshell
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
    function setAirplane(on: bool): void {
        if (fixture)
            remember({ airplane: on, wifiEnabled: !on });
        else
            real.setAirplane(on);
        Bluetooth.setAirplane(on);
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
    QtObject {
        id: real
        readonly property bool available: false
        readonly property string reason: Strings.network.noService
        readonly property bool wifiPresent: false
        readonly property bool wifiBlocked: false
        readonly property bool wifiEnabled: false
        readonly property bool airplane: false
        readonly property bool scanning: false
        readonly property var networks: []
        readonly property var wired: ({ present: false, cable: false, connected: false, ip: "", speed: 0, name: "" })
        readonly property var ask: null
        function setWifi(on: bool): void {}
        function setAirplane(on: bool): void {}
        function scan(): void {}
        function connectTo(id: string): void {}
        function submitSecret(id: string, secret: string): void {}
        function cancelSecret(): void {}
        function disconnectFrom(id: string): void {}
        function forget(id: string): void {}
    }
}
