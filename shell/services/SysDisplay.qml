pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../strings"

// spec 019 (contracts/system-provider.md): the Display rows. Since spec 018 (FR-058) Display keeps only
// the light of the screen here (Night light is its own row; Arrange displays… is an action that opens
// the DISPLAYS tab): resolution, refresh and scale moved to that tab, with the re-read (Displays.qml).
// brightness: the % that Osd.qml reads, written with brightnessctl to the same device (R7, FR-020 to
// FR-022). The "brightness" fixture comes first: null = no backlight, { percent, device, tool };
// tool false = no brightnessctl. Under it a write stays in memory, and under any fixture nothing is
// written to the system (FR-009). Nothing is saved (FR-017).
Singleton {
    id: root

    // --- the backlight ----------------------------------------------------------------------------
    readonly property bool fixed: Fixtures.has("brightness")
    readonly property var fixture: fixed ? (Fixtures.get("brightness") ?? null) : null
    readonly property bool hasBacklight: fixed ? fixture !== null : Osd.brightnessAvailable
    readonly property bool hasTool: fixed ? fixture?.tool !== false : toolFound
    property bool toolFound: false
    property int written: -1                     // under the fixture: what a write left in memory
    readonly property int realPercent: fixed ? (written >= 0 ? written : Number(fixture?.percent ?? 0)) : Osd.brightnessPercent
    property int asked: -1                       // what the row shows until the system answers (300 ms)
    property int waiting: -1                     // the last position asked while a write runs
    property string failNote: ""

    function write(percent: int): void {
        writer.command = ["brightnessctl", `--device=${Osd.backlightDevice}`, "set", `${percent}%`];
        writer.running = true;
    }
    Process {
        id: writer
        onExited: code => {
            if (root.waiting >= 0) {             // held key: only the last position counts
                const next = root.waiting;
                root.waiting = -1;
                root.write(next);
                return;
            }
            Osd.readBrightness();
            if (code !== 0) {
                root.asked = -1;
                root.failNote = Strings.settings.sys.brightnessWriteFailed;
            }
        }
    }
    Timer {
        id: askedHold
        interval: 300
        onTriggered: {
            if (writer.running || root.waiting >= 0)
                restart();
            else
                root.asked = -1;
        }
    }
    Connections {
        target: Osd
        function onBrightnessPercentChanged(): void {
            if (Osd.brightnessPercent === root.asked && !writer.running && root.waiting < 0)
                root.asked = -1;
        }
    }
    Process {
        running: true
        command: ["sh", "-c", "command -v brightnessctl"]
        onExited: code => root.toolFound = code === 0
    }
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            root.written = -1;
            root.asked = -1;
            root.waiting = -1;
            root.failNote = "";
        }
    }

    // --- the provider -----------------------------------------------------------------------------
    function levelsOf(key: string): var {
        return [];
    }
    function labelsOf(key: string): var {
        return [];
    }
    function levelOf(key: string): var {
        if (key !== "brightness" || !hasBacklight)
            return null;
        return asked >= 0 ? asked : realPercent >= 0 ? realPercent : null;
    }
    function setLevel(key: string, level: var): void {
        if (key !== "brightness" || !available(key))
            return;
        const r = rangeOf(key);
        const percent = Math.max(r.min, Math.min(r.max, Math.round(Number(level)) || 0));
        failNote = "";
        if (fixed) {
            written = percent;
            return;
        }
        if (Fixtures.active)
            return;
        asked = percent;
        askedHold.restart();
        if (writer.running)
            waiting = percent;
        else
            write(percent);
    }
    function available(key: string): bool {
        return key === "brightness" && hasBacklight && hasTool;
    }
    function reason(key: string): string {
        if (available(key))
            return "";
        return hasBacklight ? Strings.settings.sys.noBrightnessctl : Strings.settings.sys.noBacklight;
    }
    function rangeOf(key: string): var {
        // Not below 5% by the row, so the screen doesn't go dark on a click (FR-022). With no backlight
        // the track stays empty.
        return key === "brightness" && hasBacklight ? { min: 5, max: 100 } : { min: 0, max: 100 };
    }
    function note(key: string): string {
        return key === "brightness" ? failNote : "";
    }
    function metaOf(key: string): var {
        return [];
    }
}
