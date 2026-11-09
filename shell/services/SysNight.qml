pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../strings"
import "nightsun.js" as Sun

// spec 019, luz-noturna (plan.md, item 2): the rows Night light, Starts at, Ends at and Warmth
// (sys.night.mode / .start / .end / .warmth). What the person chooses goes to night.* in
// SettingsState; a row nobody changed saves nothing (FR-048). Whether the screen is warm is worked
// out again from the clock every minute, on every change and after a clock jump (FR-055, FR-056);
// nothing is scheduled. The colour itself is the adapter's: Compositor.nightLightSet(kelvin) starts,
// retunes or stops the product's hyprsunset (FR-062, FR-065). Under any fixture nothing is run nor
// read from the system (FR-066); the "nightLight" fixture is { tool, foreign, zone, failStart }.
//
// Phase 1 (tasks L005): not in the qmldir nor in SysProviders yet, and the adapter members don't
// exist yet, so they are called only when present. The texts move to Strings.settings.sys in L009,
// under the same names; until then the ones below answer.
Singleton {
    id: root

    // --- what the person chooses ---------------------------------------------------------------
    readonly property var savedKeys: ({ mode: "night.mode", start: "night.start", end: "night.end", warmth: "night.warmth" })
    readonly property var defaults: ({ mode: "off", start: "20:00", end: "06:00", warmth: "medium" })   // FR-048
    readonly property var modes: ["off", "on", "schedule", "sun"]
    readonly property var warmths: ["low", "medium", "high", "max"]
    readonly property var halfHours: Sun.halfHours()

    // --- texts (L009 moves them to Strings.settings.sys) ---------------------------------------
    readonly property var fallbackText: ({
        nightModes: ["Off", "On", "Scheduled", "Sunset to sunrise"],
        nightWarmths: ["Low", "Medium", "High", "Max"],
        nightNoTool: "hyprsunset is not installed.",
        nightForeign: "%1 is running and sets the screen colors. Night light here stays off while it runs.",
        nightSame: "Starts and ends at the same time.",
        nightNoPlace: "No place for this time zone. Using %1 to %2.",
        nightPolarDay: "The sun doesn't set today. Night light stays off.",
        nightPolarNight: "The sun doesn't rise today. Night light stays on.",
        nightFailed: "Night light could not start: %1.",
        nightWarmUntil: "Warm until %1",
        nightNeutralUntil: "Neutral until %1",
        nightWarm: "Warm",
        nightNeutral: "Neutral",
        nightOff: "Off",
        nightPlaceFrom: "%1, from the time zone",
        nightKelvin: "%1 K",
        nightStateLabel: "STATE",
        nightSunsetLabel: "SUNSET",
        nightSunriseLabel: "SUNRISE",
        nightPlaceLabel: "PLACE",
        nightKelvinLabel: "KELVIN"
    })
    function text(id: string): var {
        const s = Strings.settings.sys;
        const v = s ? s[id] : undefined;
        return v !== undefined ? v : fallbackText[id];
    }

    // --- the fixture ---------------------------------------------------------------------------
    readonly property bool fixed: Fixtures.has("nightLight")
    readonly property var fixture: fixed ? (Fixtures.get("nightLight") ?? {}) : null

    // --- the machine ---------------------------------------------------------------------------
    property bool toolFound: false
    property string foreignFound: ""             // the name of another colour tool running, or ""
    property string systemZone: ""               // from timedatectl
    readonly property bool hasTool: fixed ? fixture.tool !== false : toolFound
    readonly property string foreign: fixed ? String(fixture.foreign ?? "") : foreignFound
    readonly property string zone: fixed ? Sun.zoneName(fixture.zone ?? "")
        : (Sun.zoneName(Quickshell.env("TZ") ?? "") || systemZone)
    property var places: ({})                    // zone → { lat, lon, city }, from zone.tab and zone1970.tab
    readonly property var place: zone !== "" && Object.prototype.hasOwnProperty.call(places, zone) ? places[zone] : null

    // --- the adapter, or the fixture's stand-in ------------------------------------------------
    property int fixtureKelvin: 0                // under the fixture: the last request
    readonly property var backendState: fixed
        ? { running: fixtureKelvin > 0 && hasTool && fixture.failStart !== true, pid: 0, kelvin: fixtureKelvin,
            error: fixtureKelvin > 0 && fixture.failStart === true ? "blocked" : "", tries: fixture.failStart === true ? 3 : 0 }
        : (Compositor.nightLightState ?? { running: false, pid: 0, kelvin: 0, error: "", tries: 0 })

    // --- the state of now ----------------------------------------------------------------------
    property var current: ({ warm: false, kelvin: 0, next: "", why: "", sunrise: "", sunset: "" })
    property int asked: -1                       // the last kelvin asked of the adapter (0 = normal)
    property double lastTick: 0                  // Clock.date of the last check, in ms
    property int lastMinute: -1
    property bool foreignFresh: false            // set only while the foreign check's answer is evaluated

    function has(map: var, key: string): bool {
        return Object.prototype.hasOwnProperty.call(map, key);
    }
    function choice(): var {
        return { mode: levelOf("mode"), start: levelOf("start"), end: levelOf("end"), warmth: levelOf("warmth") };
    }

    // Works the state out again, and asks the adapter only when the request changes. `again` sends the
    // temperature once more even if it didn't (FR-056, after a clock jump).
    function evaluate(again: bool): void {
        const s = Sun.stateAt(choice(), place, Clock.date);
        current = s;
        // FR-060, FR-061: without the tool, or with somebody else's running, the product's stays off.
        const kelvin = available("mode") ? s.kelvin : 0;
        if (kelvin === asked) {
            if (again && kelvin > 0)
                refresh();
            return;
        }
        // FR-061: before starting the product's, look for somebody else's; the answer comes back here.
        if (kelvin > 0 && asked <= 0 && !fixed && !Fixtures.active && !foreignFresh) {
            checkForeign();
            return;
        }
        asked = kelvin;
        request(kelvin);
    }
    function request(kelvin: int): void {
        if (fixed) {
            fixtureKelvin = kelvin;
            return;
        }
        if (Fixtures.active)
            return;
        if (typeof Compositor.nightLightSet === "function")
            Compositor.nightLightSet(kelvin);
    }
    function refresh(): void {
        if (!fixed && !Fixtures.active && typeof Compositor.nightLightRefresh === "function")
            Compositor.nightLightRefresh();
    }

    // --- the provider --------------------------------------------------------------------------
    function levelsOf(key: string): var {
        switch (key) {
        case "mode":
            return modes;
        case "start":
        case "end":
            return halfHours;
        case "warmth":
            return warmths;
        }
        return [];
    }
    function labelsOf(key: string): var {
        switch (key) {
        case "mode":
            return text("nightModes");
        case "start":
        case "end":
            return halfHours;
        case "warmth":
            return text("nightWarmths");
        }
        return [];
    }
    function levelOf(key: string): var {
        if (!has(savedKeys, key))
            return null;
        const saved = SettingsState.get(savedKeys[key], undefined);
        return levelsOf(key).includes(saved) ? saved : defaults[key];
    }
    function setLevel(key: string, level: var): void {
        // The end of a list, or the value in use: nothing changed, nothing saved (FR-025).
        if (!has(savedKeys, key) || level === levelOf(key) || !levelsOf(key).includes(level))
            return;
        // SettingsState lives in memory under fixtures, so this never reaches the disk then.
        SettingsState.set(savedKeys[key], level);
        evaluate(false);
    }
    function available(key: string): bool {
        return hasTool && foreign === "";
    }
    function reason(key: string): string {
        if (!hasTool)
            return text("nightNoTool");
        if (foreign !== "")
            return text("nightForeign").arg(foreign);
        return "";
    }
    // The card's lines before NOW (plan.md, item 2).
    function stateText(): string {
        const s = current;
        if (levelOf("mode") === "off" || !available("mode"))
            return text("nightOff");
        if (s.next === "")
            return s.warm ? text("nightWarm") : text("nightNeutral");
        return (s.warm ? text("nightWarmUntil") : text("nightNeutralUntil")).arg(s.next);
    }
    function metaOf(key: string): var {
        if (key === "warmth")
            return [{ label: text("nightKelvinLabel"), value: text("nightKelvin").arg(Sun.warmthKelvin[levelOf("warmth")]) }];
        if (key !== "mode")
            return [];
        const out = [{ label: text("nightStateLabel"), value: stateText() }];
        if (levelOf("mode") === "sun" && place) {
            if (current.sunset !== "")
                out.push({ label: text("nightSunsetLabel"), value: current.sunset });
            if (current.sunrise !== "")
                out.push({ label: text("nightSunriseLabel"), value: current.sunrise });
            out.push({ label: text("nightPlaceLabel"), value: text("nightPlaceFrom").arg(place.city) });
        }
        return out;
    }
    function note(key: string): string {
        if (key !== "mode")
            return "";
        const b = backendState;
        if (b && b.error !== "" && b.tries >= 3)
            return text("nightFailed").arg(b.error);      // FR-064
        const mode = levelOf("mode");
        switch (current.why) {
        case "same":
            return text("nightSame");
        case "noplace":
            return mode === "sun" ? text("nightNoPlace").arg(levelOf("start")).arg(levelOf("end")) : "";
        case "polarday":
            return text("nightPolarDay");
        case "polarnight":
            return text("nightPolarNight");
        }
        return "";
    }
    // FR-052: back to Off and the defaults; the screen back to normal.
    function resetSaved(): void {
        SettingsState.patch({}, Object.values(savedKeys));
        evaluate(false);
    }
    // The "night" part of `settings dump` (plan.md, item 5); L010 wires it in.
    function dump(): var {
        const b = backendState;
        return {
            mode: levelOf("mode"), start: levelOf("start"), end: levelOf("end"), warmth: levelOf("warmth"),
            kelvin: Sun.warmthKelvin[levelOf("warmth")], asked: Math.max(asked, 0), warm: current.warm,
            next: current.next, why: current.why, sunrise: current.sunrise, sunset: current.sunset,
            zone: zone, place: place ? place.city : "", tool: hasTool, foreign: foreign,
            running: b ? b.running === true : false, error: b ? String(b.error ?? "") : ""
        };
    }

    // --- the clock -----------------------------------------------------------------------------
    // Clock.date moves every second (or when a test loads another "clock" fixture): a new minute is
    // a new check (FR-055), and a jump of more than 90 s (the machine woke up, the clock was set)
    // sends the temperature again (FR-056).
    Connections {
        target: Clock
        function onDateChanged(): void {
            const now = Clock.date.getTime();
            const jumped = root.lastTick > 0 && Math.abs(now - root.lastTick) > 90000;
            const minute = Math.floor(now / 60000);
            root.lastTick = now;
            if (!jumped && minute === root.lastMinute)
                return;
            const newMinute = minute !== root.lastMinute;
            root.lastMinute = minute;
            root.evaluate(jumped);
            // FR-061: every minute while the product's light is on, and while somebody else's tool
            // keeps it off (so the rows come back within a minute of it leaving).
            if (newMinute && (root.asked > 0 || root.foreignFound !== "") && !Fixtures.active)
                root.checkForeign();
        }
    }
    Connections {
        target: Fixtures
        function onDataChanged(): void {
            root.fixtureKelvin = 0;
            root.asked = -1;
            root.evaluate(false);
        }
    }

    // --- the time zone and its place (FR-057) --------------------------------------------------
    // zone.tab first: it has a line for every zone of a country (Europe/Oslo, Arctic/Longyearbyen),
    // which zone1970.tab folds into another country's (L003); then zone1970.tab.
    FileView {
        id: zoneTab
        path: "/usr/share/zoneinfo/zone.tab"
        printErrors: false
        onLoaded: root.readPlaces()
        onLoadFailed: root.readPlaces()
    }
    FileView {
        id: zone1970
        path: "/usr/share/zoneinfo/zone1970.tab"
        printErrors: false
        onLoaded: root.readPlaces()
        onLoadFailed: root.readPlaces()
    }
    function readPlaces(): void {
        const t = {};
        if (zoneTab.loaded)
            Sun.parseZoneTab(zoneTab.text(), t);
        if (zone1970.loaded)
            Sun.parseZoneTab(zone1970.text(), t);
        places = t;
        evaluate(false);
    }
    Process {
        id: timezone
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        stdout: StdioCollector {
            onStreamFinished: {
                const z = Sun.zoneName(this.text);
                if (z !== root.systemZone) {
                    root.systemZone = z;
                    root.evaluate(false);
                }
            }
        }
    }
    function readMachine(): void {
        if (Fixtures.active)
            return;
        if (!timezone.running)
            timezone.running = true;
        if (!toolCheck.running)
            toolCheck.running = true;
        checkForeign();
    }
    Timer {
        interval: 3600000                        // the zone, every hour (FR-057)
        repeat: true
        running: !Fixtures.active
        onTriggered: root.readMachine()
    }
    Connections {
        target: SettingsModel
        function onWatchingChanged(): void {
            if (SettingsModel.watching === "display")
                root.readMachine();
        }
    }

    // --- the tool, and somebody else's (FR-060, FR-061) -----------------------------------------
    Process {
        id: toolCheck
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => {
            const found = code === 0;
            if (found !== root.toolFound) {
                root.toolFound = found;
                root.evaluate(false);
            }
        }
    }
    function checkForeign(): void {
        if (!foreignCheck.running)
            foreignCheck.running = true;
    }
    Process {
        id: foreignCheck
        // On the command line: a process name has 15 characters at most, and wl-gammarelay-rs has 16.
        command: ["pgrep", "-a", "-f", "^([^ ]*/)?(hyprsunset|wlsunset|gammastep|wl-gammarelay-rs)( |$)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const own = Number(root.backendState?.pid ?? 0);
                let name = "";
                for (const line of this.text.split("\n")) {
                    const m = /^(\d+)\s+(\S+)/.exec(line);
                    if (!m || Number(m[1]) === own)
                        continue;
                    name = m[2].split("/").pop();
                    break;
                }
                root.foreignFound = name;
                // Found one: the product's goes off (asked → 0); none: a start that waited goes on.
                root.foreignFresh = true;
                root.evaluate(false);
                root.foreignFresh = false;
            }
        }
    }

    Component.onCompleted: {
        readMachine();
        evaluate(false);
    }
}
