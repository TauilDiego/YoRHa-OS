pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../strings"

// Battery Reading of UPower's display device (research R2), or the "battery" fixture
// (null = no battery, or { percent, charging }). No battery → available false.
// The power source (spec 017, FR-090): onAC, which Never sleep's lid hold depends on. UPower's OnBattery when its
// daemon is there; without it, the supplies of /sys/class/power_supply (type Mains or USB*, online), read every 3 s
// while Never sleep is on; a machine with neither counts as on AC (a desktop). YORHA_POWER_SOURCE (environment only,
// never in the catalog, like FR-072's YORHA_IDLE_SCALE) names a file whose text is "ac" or "battery": the lab's VM
// has no battery, and this is how it goes on and off AC.
Singleton {
    id: root

    readonly property var bat: {
        let value = 0;
        let charging = false;
        let present = false;
        if (Fixtures.has("battery")) {
            const f = Fixtures.get("battery");
            present = f !== null && typeof f === "object";
            value = present ? Number(f.percent) / 100 : 0;
            charging = present && f.charging === true;
        } else {
            const d = upowerInstalled ? UPower.displayDevice : null;
            present = !!d && d.isLaptopBattery && d.isPresent;
            value = present ? d.percentage : 0;
            charging = present && d.state === UPowerDeviceState.Charging;
        }
        value = isFinite(value) ? Math.max(0, Math.min(1, value)) : 0;
        return {
            key: "bat",
            label: Strings.bat,
            value: value,
            critical: present && value < 0.15 && !charging,
            extra: charging ? "charging" : "none",
            available: present
        };
    }

    // spec 021 (front A, contracts/servicos.md "Battery"; item S1 of 023): seconds until empty and until full, from
    // UPower's display device; 0 = not known (and always 0 without UPower or a battery). The "battery" fixture
    // can give them (timeToEmpty, timeToFull).
    readonly property int timeToEmpty: timeOf("timeToEmpty")
    readonly property int timeToFull: timeOf("timeToFull")
    function timeOf(key: string): int {
        let t = 0;
        if (Fixtures.has("battery"))
            t = Number(Fixtures.get("battery")?.[key] ?? 0);
        else if (bat.available)
            t = Number(UPower.displayDevice?.[key] ?? 0);
        return isFinite(t) && t > 0 ? Math.round(t) : 0;
    }

    // Touching UPower without its daemon logs two warnings (quickshell.dbus/service.upower), so
    // it is only used when D-Bus can activate it. Without it there is simply no battery.
    readonly property bool upowerInstalled: upowerService.loaded

    FileView {
        id: upowerService
        path: "/usr/share/dbus-1/system-services/org.freedesktop.UPower.service"
        blockLoading: true     // known before the first lid hold (FR-087): never a moment "on AC" by default
        printErrors: false
    }

    // --- the power source (FR-090) -------------------------------------------------------------------------
    readonly property string testFile: String(Quickshell.env("YORHA_POWER_SOURCE") ?? "")
    readonly property string acSource: testFile !== "" ? "test" : upowerInstalled ? "upower" : sysMains ? "sysfs" : "none"
    readonly property bool onAC: {
        switch (acSource) {
        case "test":
            return String(testSource.text() ?? "").trim() !== "battery";
        case "upower":
            return !UPower.onBattery;
        case "sysfs":
            return sysOnline;
        }
        return true;
    }
    onOnACChanged: console.info(`battery: ${onAC ? "on AC power" : "on battery"} (${acSource})`)
    FileView {
        id: testSource
        path: root.testFile
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    // Without UPower: a Mains (or USB charger) supply in /sys/class/power_supply, and whether one is online.
    property bool sysMains: false
    property bool sysOnline: true
    Process {
        id: sysRead
        // Mains, and the USB(-C) chargers (USB, USB_C, USB_PD…): a laptop charged by USB-C shows its ACAD offline.
        command: ["sh", "-c", 'for s in /sys/class/power_supply/*; do case "$(cat "$s/type" 2>/dev/null)" in Mains|USB*) echo "m $(cat "$s/online" 2>/dev/null)" ;; esac; done; true']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).split("\n").filter(l => l.startsWith("m "));
                root.sysMains = lines.length > 0;
                root.sysOnline = lines.length === 0 || lines.some(l => l.trim() === "m 1");
            }
        }
    }
    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.testFile === "" && !root.upowerInstalled && Settings.powerNeverSleep && !Fixtures.active
        onTriggered: if (!sysRead.running) sysRead.running = true
    }
}
