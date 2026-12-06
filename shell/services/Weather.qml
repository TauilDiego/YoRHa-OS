pragma Singleton

import QtQuick
import Quickshell

// spec 021: the weather (contracts/servicos.md "Weather", data-model "Clima"). One request at a time for every bar,
// by curl in a Process (R7); location Automatic (the IP chain, once per start, FR-084) or City (FR-051, FR-059).
// FRONT 0 SKELETON: the whole interface and the whole fixture path (domain `weather`: { state, reading, location,
// results }; with it no network Process is ever made, FR-069). The real path is empty: `off` with Weather Off,
// `no-location` otherwise, no request (front D).
Singleton {
    id: root

    readonly property bool fixture: Fixtures.has("weather")
    readonly property var f: fixture ? (Fixtures.get("weather") ?? {}) : ({})
    readonly property bool enabled: Settings.valueOf("weather.enabled") === true
    readonly property string units: Settings.valueOf("weather.units") === "f" ? "F" : "C"
    readonly property string mode: Settings.valueOf("weather.location") === "city" ? "city" : "auto"

    readonly property var states: ["off", "locating", "no-location", "ok", "stale", "no-data"]
    // off | locating | no-location | ok | stale | no-data
    readonly property string state: !enabled ? "off"
        : fixture ? (states.includes(f.state) ? f.state : "no-data")
        : "no-location"                              // real path: front D
    // { temp, unit, code, isDay, icon, feels, at, daily: [{ code, max, min }] × 4 } or null
    readonly property var reading: enabled && fixture && f.reading && typeof f.reading === "object" ? normalized(f.reading) : null
    // { mode, source, name, region, country, lat, lon, timezone, at } or null
    readonly property var location: fixture && f.location && typeof f.location === "object" ? f.location : null
    property int ipRequests: 0
    property bool searching: false
    readonly property var results: fixture && Array.isArray(f.results) ? f.results.slice(0, 10) : []
    property string lastError: ""

    // FR-049: rounded, −0 shown as 0
    function roundTemp(t: real): int {
        const r = Math.round(t);
        return Object.is(r, -0) ? 0 : r;
    }
    // WMO code → one of the 8 shapes (data-model "Ícone")
    function iconOf(code: int, isDay: bool): string {
        if (code === 0) return isDay ? "clear-day" : "clear-night";
        if (code === 1 || code === 2) return "few-clouds";
        if (code === 3) return "cloudy";
        if (code === 45 || code === 48) return "fog";
        if ((code >= 51 && code <= 57) || (code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return "rain";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snow";
        if (code === 95 || code === 96 || code === 99) return "storm";
        return "cloudy";
    }
    function normalized(r: var): var {
        const code = Number(r.code ?? 3);
        const isDay = r.isDay !== false && r.isDay !== 0;
        return {
            temp: roundTemp(Number(r.temp ?? 0)), unit: String(r.unit ?? units), code: code, isDay: isDay,
            icon: String(r.icon ?? iconOf(code, isDay)), feels: roundTemp(Number(r.feels ?? r.temp ?? 0)), at: String(r.at ?? ""),
            daily: Array.isArray(r.daily) ? r.daily.slice(0, 4).map(d => ({ code: Number(d.code ?? 3), max: roundTemp(Number(d.max ?? 0)),
                                                                               min: roundTemp(Number(d.min ?? 0)) })) : []
        };
    }

    function locateAgain(): string { return fixture ? "fixture" : "not yet"; }        // front D
    function search(name: string): string { return fixture ? "fixture" : "not yet"; }  // front D
    function chooseCity(index: int): string { return fixture ? "fixture" : "not yet"; } // front D
    function refresh(): string { return fixture ? "fixture" : "not yet"; }             // front D

    function dump(): var {
        return {
            state: state, icon: reading?.icon ?? "", temp: reading ? reading.temp : null, unit: reading?.unit ?? units,
            city: location?.name ?? "", updated: reading?.at ?? "", fixture: fixture,
            location: { mode: location?.mode ?? mode, source: location?.source ?? "", name: location?.name ?? "", ipRequests: ipRequests }
        };
    }
}
