pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../strings"

// spec 019 (contracts/system-provider.md): the Power rows.
// battery (FR-019, R8): what Battery.qml reads ("64%", "87% · charging"), or dims with why it can't. It
// only reads. The fixture's "battery" domain comes through Battery.qml.
// profile (wave 3, the owner's option A of 06.11): power-profiles-daemon's active profile, read through
// Quickshell's PowerProfiles (it follows changes made outside the shell) and written with busctl, so a
// refused write comes back as an exit code and a note instead of a log warning. Only the profiles the
// machine offers are listed: power-saver and balanced always (ppd has a placeholder driver for them),
// performance when a driver gives it. Without the daemon the row dims with why. ppd keeps the profile
// itself, so nothing is saved here (FR-017). The "powerProfile" fixture comes first: null = no daemon,
// { profile, performance, degraded }; under it a write stays in memory, and under any fixture nothing
// is written to the system (FR-009).
// lid (spec 017, FR-046 to FR-049): Lid closed, read only: what closing the lid does now (Lid.qml), the
// card's two cases and sleep mode (metaOf), and the note when the machine would stay awake or could sleep
// deeper. Dimmed with "No lid on this machine." without a lid.
Singleton {
    id: root

    // --- power-profiles-daemon ---------------------------------------------------------------------
    // Touching PowerProfiles without the daemon logs warnings (quickshell.service.powerprofiles), so it is
    // only used when D-Bus can activate it, as Battery.qml does with UPower.
    readonly property bool ppdInstalled: ppdService.loaded
    FileView {
        id: ppdService
        path: "/usr/share/dbus-1/system-services/org.freedesktop.UPower.PowerProfiles.service"
        printErrors: false
    }

    readonly property var profileIds: ["power-saver", "balanced", "performance"]
    readonly property var degradedIds: ["", "lap-detected", "high-operating-temperature"]

    readonly property bool fixed: Fixtures.has("powerProfile")
    readonly property var fixture: fixed ? (Fixtures.get("powerProfile") ?? null) : null
    readonly property bool hasDaemon: fixed ? fixture !== null : ppdInstalled
    readonly property bool hasPerformance: fixed ? fixture !== null && fixture.performance !== false
                                                 : ppdInstalled && PowerProfiles.hasPerformanceProfile
    readonly property string realProfile: {
        if (!hasDaemon)
            return "";
        if (fixed)
            return written !== "" ? written : String(fixture.profile ?? "balanced");
        return profileIds[PowerProfiles.profile] ?? "";
    }
    readonly property string degraded: {
        if (!hasDaemon)
            return "";
        if (fixed)
            return String(fixture.degraded ?? "");
        return degradedIds[PowerProfiles.degradationReason] ?? "";
    }
    property string written: ""                  // under the fixture: what a write left in memory
    property string asked: ""                    // what the row shows until ppd answers (300 ms)
    property string failNote: ""

    Process {
        id: writer
        onExited: code => {
            if (code !== 0) {
                root.asked = "";
                root.failNote = Strings.settings.sys.profileWriteFailed;
            }
        }
    }
    Timer {
        id: askedHold
        interval: 300
        onTriggered: {
            if (writer.running)
                restart();
            else
                root.asked = "";
        }
    }
    onRealProfileChanged: {
        if (realProfile === asked && !writer.running)
            asked = "";
    }
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            root.written = "";
            root.asked = "";
            root.failNote = "";
        }
    }

    // --- the provider -------------------------------------------------------------------------------
    function levelsOf(key: string): var {
        if (key !== "profile" || !hasDaemon)
            return [];
        return hasPerformance ? profileIds : profileIds.slice(0, 2);
    }
    function labelsOf(key: string): var {
        const names = Strings.settings.sys.profileNames;
        return levelsOf(key).map(id => names[id] ?? id);
    }
    function levelOf(key: string): var {
        if (key === "lid")                       // spec 017
            return Lid.hasLid ? Lid.actionLabel() : "";     // FR-090: "Lock only (on AC)", "Suspend (on battery)"
        if (key === "profile")
            return !hasDaemon ? null : asked !== "" ? asked : realProfile;
        const bat = Battery.bat;
        if (key !== "battery" || !bat.available)
            return "";
        const percent = `${Math.round(bat.value * 100)}%`;
        return bat.extra === "charging" ? `${percent} · ${Strings.settings.sys.charging}` : percent;
    }
    function setLevel(key: string, level: var): void {
        if (key !== "profile" || !available(key) || !levelsOf(key).includes(String(level)))
            return;
        const id = String(level);
        failNote = "";
        if (fixed) {
            written = id;
            return;
        }
        if (Fixtures.active || id === levelOf(key))
            return;
        asked = id;
        askedHold.restart();
        writer.command = ["busctl", "--system", "--allow-interactive-authorization=no", "set-property",
                          "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles",
                          "org.freedesktop.UPower.PowerProfiles", "ActiveProfile", "s", id];
        writer.running = true;
    }
    function available(key: string): bool {
        if (key === "lid")                       // spec 017
            return Lid.hasLid;
        if (key === "profile")
            return hasDaemon;
        return key === "battery" && Battery.bat.available;
    }
    function reason(key: string): string {
        if (available(key))
            return "";
        if (key === "lid")                       // spec 017
            return Strings.settings.power.noLid;
        if (key === "profile")
            return Strings.settings.sys.noPowerProfiles;
        // Under the fixture, the machine "has" UPower: `null` there means no battery.
        return Fixtures.has("battery") || Battery.upowerInstalled ? Strings.settings.sys.noBattery : Strings.settings.sys.noUpower;
    }
    // spec 017: Lid closed's card rows before NOW; the other rows have none.
    function metaOf(key: string): var {
        return key === "lid" && Lid.hasLid ? Lid.metaOf() : [];
    }
    // spec 017: Enter on Lid closed copies the deep sleep command (FR-049), never runs it. True when it did.
    function activate(key: string): bool {
        return key === "lid" && Lid.copyDeepCommand();
    }
    function rangeOf(key: string): var {
        return { min: 0, max: 100 };
    }
    // A refused write first; else why performance is held back right now (ppd's degradation reason).
    function note(key: string): string {
        if (key === "lid")                       // spec 017
            return Lid.note();
        if (key !== "profile" || !hasDaemon)
            return "";
        if (failNote !== "")
            return failNote;
        if (degraded === "lap-detected")
            return Strings.settings.sys.profileLap;
        return degraded !== "" ? Strings.settings.sys.profileHot : "";
    }
}
