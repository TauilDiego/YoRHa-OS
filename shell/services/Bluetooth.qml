pragma Singleton

import QtQuick
import Quickshell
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
    readonly property var ask: fixture ? mem.ask ?? f.ask ?? null : real.ask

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
    QtObject {
        id: real
        readonly property bool available: false
        readonly property string reason: Strings.bluetooth.noService
        readonly property bool present: false
        readonly property bool blocked: false
        readonly property bool enabled: false
        readonly property bool discovering: false
        readonly property var devices: []
        readonly property var ask: null
        function setEnabled(on: bool): void {}
        function setDiscovering(on: bool): void {}
        function pair(id: string): void {}
        function confirmPasskey(id: string, accept: bool): void {}
        function submitPin(id: string, pin: string): void {}
        function cancelPair(id: string): void {}
        function connectTo(id: string): void {}
        function disconnectFrom(id: string): void {}
        function forget(id: string): void {}
    }
}
