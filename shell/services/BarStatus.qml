pragma Singleton

import QtQuick
import Quickshell
import "../strings"

// spec 021: the status icons' state (contracts/servicos.md "BarStatus", data-model "Ícone de estado"). Only a
// translation of what Audio/SysAudio, Network, Bluetooth, Battery/SysPower, SysNight, Settings (Never sleep) and
// Compositor.keyboardLayouts already know: no Timer, no Process (FR-014).
// FRONT 0 SKELETON: the whole interface and the whole fixture path (domain `status`: { network: { state, level, name },
// bluetooth: { state, connected }, sound: { volume, muted }, battery: { percent, charging, timeToEmpty } | null,
// layouts: [...] }). The real path is empty (no icons, no tags): front A.
Singleton {
    id: root

    readonly property bool fixture: Fixtures.has("status")
    readonly property var f: fixture ? (Fixtures.get("status") ?? {}) : ({})
    // P1 (decided by the plan's recommendation on 06.12, revisable by the owner): the wheel on the sound icon steps 5
    readonly property int wheelStep: 5
    readonly property var order: ["layout", "network", "bluetooth", "sound", "battery"]
    readonly property var categories: ({ layout: "keyboard", network: "network", bluetooth: "bluetooth", sound: "sound", battery: "power" })

    // in-memory changes under a fixture (the wheel, the mute), so the tests see them
    property var mem: ({})
    readonly property var icons: fixture ? fromFixture(f, mem) : []    // real path: front A
    readonly property var tags: fixture && Array.isArray(f.tags) ? f.tags.filter(t => t === "awake" || t === "night") : []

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
        // real path: SysAudio.setLevel("volume", …) within rangeOf("volume") (front A)
    }
    function toggleMute(): void {
        if (fixture) {
            const s = icons.find(i => i.kind === "sound");
            if (s)
                mem = Object.assign({}, mem, { muted: s.state !== "muted" });
            return;
        }
        // real path: SysAudio.setLevel("mute", …) (front A)
    }
}
