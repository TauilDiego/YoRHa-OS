pragma Singleton

import QtQuick
import Quickshell
import "../strings"

// spec 021: the status icons' state (contracts/servicos.md "BarStatus", data-model "Ícone de estado"). Only a
// translation of what Audio/SysAudio, Network, Bluetooth, Battery/SysPower, SysNight, Settings (Never sleep) and
// Compositor.keyboardLayouts already know: no Timer, no Process (FR-014).
// The fixture path: domain `status` ({ network: { state, level, name }, bluetooth: { state, connected }, sound: { volume,
// muted }, battery: { percent, charging, timeToEmpty } | null, layouts: [...], tags: [...] }), which wins over the other
// services' domains only here. The real path (front A): one binding over the services' properties, so a change there
// shows within a frame; the cable's changes reach Network through its link watcher (probe E1).
// A missing piece of hardware (no battery, no Bluetooth adapter, no output, one layout) is not in the list (FR-011).
Singleton {
    id: root

    readonly property bool fixture: Fixtures.has("status")
    readonly property var f: fixture ? (Fixtures.get("status") ?? {}) : ({})
    // P1 (decided by the plan's recommendation on 06.12, revisable by the owner): the wheel on the sound icon steps 5
    readonly property int wheelStep: 5
    readonly property var order: ["layout", "network", "bluetooth", "sound", "battery"]
    readonly property var categories: ({ layout: "keyboard", network: "network", bluetooth: "bluetooth", sound: "sound", battery: "power" })

    // in-memory changes under a fixture (the wheel, the mute), so the tests see them; a new fixture starts over
    property var mem: ({})
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            root.mem = {};
        }
    }
    readonly property var icons: fixture ? fromFixture(f, mem) : realIcons
    readonly property var tags: fixture ? (Array.isArray(f.tags) ? f.tags.filter(t => t === "awake" || t === "night") : [])
        : [Settings.powerNeverSleep ? "awake" : "", SysNight.current?.warm === true ? "night" : ""].filter(t => t !== "")

    // --- the real path (front A) ---------------------------------------------------------------------
    // With other fixtures loaded (and no `status`), only the services that answer from their own fixture domain are
    // read, so nothing here touches D-Bus or PipeWire under a fixture (FR-069); the others are left out.
    readonly property bool fx: Fixtures.active
    readonly property var realIcons: {
        if (fixture)
            return [];
        const out = [];
        const S = Strings.bar.tips;
        // the layout, only with more than one (FR-009); the one in use from the compositor (P3: opens SYSTEM › Keyboard)
        const lay = Compositor.keyboardLayouts;
        if (lay.length > 1) {
            const i = Compositor.keyboardLayoutIndex;
            const code = String(lay[i >= 0 && i < lay.length ? i : 0]).toUpperCase();
            out.push({ kind: "layout", state: code, level: -1, value: 0, text: S.layout.arg(code) });
        }
        // the network: airplane, a cable in use, the Wi-Fi network connected, Wi-Fi off, or nothing
        if (!fx || Network.fixture) {
            const w = Network.wired;
            const cur = Network.current;
            let st = "disconnected", level = -1, text = S.noInternet;
            if (Network.airplane) {
                st = "airplane";
                text = S.airplane;
            } else if (w.present && w.cable && (w.connected || w.ip !== "")) {
                st = "wired";
                text = S.wired;
            } else if (cur) {
                st = "wifi";
                level = Math.max(0, Math.min(3, Number(cur.bars ?? 0) - 1));
                text = S.wifi.arg(String(cur.ssid ?? ""));
            } else if (Network.wifiPresent && !Network.wifiEnabled) {
                st = "off";
                text = S.wifiOff;
            }
            out.push({ kind: "network", state: st, level: level, value: 0, text: text });
        }
        // Bluetooth, only with an adapter (FR-011)
        if ((!fx || Bluetooth.fixture) && Bluetooth.available && Bluetooth.present) {
            const conn = Bluetooth.devices.filter(d => d.connected === true);
            const st = !Bluetooth.enabled || Bluetooth.blocked ? "off" : conn.length > 0 ? "connected" : "on";
            out.push({ kind: "bluetooth", state: st, level: -1, value: conn.length,
                       text: st === "connected" ? S.btConnected.arg(conn.map(d => d.name).join(", ")) : st === "off" ? S.btOff : S.btOn });
        }
        // the sound, only with an output (the volume may pass 100 by the keys)
        const sysSound = !fx || Fixtures.has("audioDevices");
        if (sysSound ? SysAudio.available("volume") : Fixtures.has("volume")) {
            const vol = Math.round(sysSound ? Number(SysAudio.levelOf("volume") ?? 0) : Number(Fixtures.get("volume")?.percent ?? 0));
            const muted = sysSound ? SysAudio.levelOf("mute") === true : Fixtures.get("volume")?.muted === true;
            out.push({ kind: "sound", state: muted ? "muted" : "ok", level: muted ? 0 : level3(vol), value: vol,
                       text: muted ? S.muted : S.volume.arg(vol) });
        }
        // the battery, only with one (UPower's percentage is 0–1: probe E2)
        const b = !fx || Fixtures.has("battery") ? Battery.bat : null;
        if (b?.available) {
            const p = Math.round(b.value * 100);
            const ch = b.extra === "charging";
            const te = Battery.timeToEmpty, tf = Battery.timeToFull;
            out.push({ kind: "battery", state: ch ? "charging" : p <= 15 ? "low" : "discharging", level: Math.max(0, Math.min(4, Math.ceil(p / 25))),
                       value: p, text: ch ? (tf > 0 ? S.chargingTime.arg(p).arg(duration(tf)) : S.charging.arg(p))
                                          : te > 0 ? S.batteryTime.arg(p).arg(duration(te)) : S.battery.arg(p) });
        }
        return out.map(i => Object.assign({ available: true, stale: false, popup: Popups.avail(i.kind) && i.kind !== "layout" ? i.kind : "",
                                            category: categories[i.kind] }, i));
    }

    function level3(v: real): int { return v <= 0 ? 0 : v <= 33 ? 1 : v <= 66 ? 2 : 3; }
    function fromFixture(d: var, m: var): var {
        const out = [];
        const S = Strings.bar.tips;
        const lay = Array.isArray(d.layouts) ? d.layouts : [];
        if (lay.length > 1)
            out.push({ kind: "layout", state: String(lay[0]).toUpperCase(), level: -1, value: 0, text: S.layout.arg(String(lay[0]).toUpperCase()) });
        if (d.network && typeof d.network === "object") {
            const n = d.network;
            const st = ["wifi", "off", "airplane", "disconnected", "wired"].includes(n.state) ? n.state : "disconnected";
            const text = st === "wifi" ? S.wifi.arg(String(n.name ?? "")) : st === "wired" ? S.wired : st === "off" ? S.wifiOff
                : st === "airplane" ? S.airplane : S.noInternet;
            out.push({ kind: "network", state: st, level: st === "wifi" ? Math.max(0, Math.min(3, Number(n.level ?? 0))) : -1, value: 0, text: text });
        }
        if (d.bluetooth && typeof d.bluetooth === "object") {
            const b = d.bluetooth;
            const st = ["off", "on", "connected"].includes(b.state) ? b.state : "on";
            out.push({ kind: "bluetooth", state: st, level: -1, value: 0,
                       text: st === "connected" ? S.btConnected.arg(String(b.connected ?? "")) : st === "off" ? S.btOff : S.btOn });
        }
        if (d.sound && typeof d.sound === "object") {
            const vol = Number(m.volume ?? d.sound.volume ?? 0);
            const muted = (m.muted ?? d.sound.muted) === true;
            out.push({ kind: "sound", state: muted ? "muted" : "ok", level: muted ? 0 : level3(vol), value: vol,
                       text: muted ? S.muted : S.volume.arg(Math.round(vol)) });
        }
        if (d.battery && typeof d.battery === "object") {
            const p = Math.round(Number(d.battery.percent ?? 0));
            const ch = d.battery.charging === true;
            const st = ch ? "charging" : p <= 15 ? "low" : "discharging";
            const t = Number(d.battery.timeToEmpty ?? 0);
            out.push({ kind: "battery", state: st, level: Math.max(0, Math.min(4, Math.ceil(p / 25))), value: p,
                       text: ch ? S.charging.arg(p) : t > 0 ? S.batteryTime.arg(p).arg(duration(t)) : S.battery.arg(p) });
        }
        return out.map(i => Object.assign({ available: true, stale: false, popup: Popups.avail(i.kind) && i.kind !== "layout" ? i.kind : "",
                                            category: categories[i.kind] }, i));
    }
    function duration(sec: real): string {
        const h = Math.floor(sec / 3600), m = Math.round((sec % 3600) / 60);
        return h > 0 ? Strings.bar.hoursMinutes.arg(h).arg(m) : Strings.bar.minutes.arg(m);
    }
    // the tooltip's text, put together when it opens (FR-012)
    function tooltip(kind: string): string {
        return icons.find(i => i.kind === kind)?.text ?? "";
    }
    // one wheel step on the sound icon: dir +1 / −1 (FR-012)
    function volumeStep(dir: int): void {
        if (fixture) {
            const s = icons.find(i => i.kind === "sound");
            if (s)
                mem = Object.assign({}, mem, { volume: Math.max(0, Math.min(100, s.value + dir * wheelStep)) });
            return;
        }
        // up never lowers a volume the keys took past the maximum; down steps from where it is
        const r = SysAudio.rangeOf("volume");
        const v = Number(SysAudio.levelOf("volume") ?? 0);
        if (!SysAudio.available("volume") || !isFinite(v))
            return;
        const next = dir > 0 ? Math.max(v, Math.min(r.max, v + wheelStep)) : Math.max(r.min, v - wheelStep);
        if (next !== v)
            SysAudio.setLevel("volume", Math.round(next));
    }
    function toggleMute(): void {
        if (fixture) {
            const s = icons.find(i => i.kind === "sound");
            if (s)
                mem = Object.assign({}, mem, { muted: s.state !== "muted" });
            return;
        }
        if (SysAudio.available("mute"))
            SysAudio.setLevel("mute", SysAudio.levelOf("mute") !== true);
    }
}
