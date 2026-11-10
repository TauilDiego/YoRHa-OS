.pragma library

// Night light (spec 019, luz-noturna/plan.md, item 3). Pure functions, no QML and no process:
// where the sun is for the time zone, when it rises and sets, and whether the screen should be warm
// right now. Nothing here schedules anything: the provider asks again every minute (FR-055).

// FR-049: the four Warmth steps, in kelvin.
var warmthKelvin = { low: 5000, medium: 4000, high: 3400, max: 2800 };

// NOAA's zenith for sunrise and sunset: refraction and the sun's radius (solareqns.PDF).
var ZENITH = 90.833;

function rad(deg) {
    return deg * Math.PI / 180;
}
function deg(r) {
    return r * 180 / Math.PI;
}
function pad2(n) {
    return (n < 10 ? "0" : "") + n;
}

// Minutes of the day → "HH:MM" (wraps around midnight).
function clockText(minutes) {
    var m = ((Math.round(minutes) % 1440) + 1440) % 1440;
    return pad2(Math.floor(m / 60)) + ":" + pad2(m % 60);
}
// "HH:MM" → minutes of the day, or -1.
function minutesOf(text) {
    var m = /^(\d{2}):(\d{2})$/.exec(String(text === undefined || text === null ? "" : text));
    if (!m || +m[1] > 23 || +m[2] > 59)
        return -1;
    return +m[1] * 60 + +m[2];
}
// The 48 half hours of Starts at and Ends at: "00:00" … "23:30".
function halfHours() {
    var out = [];
    for (var i = 0; i < 48; i++)
        out.push(clockText(i * 30));
    return out;
}

// --- the place ---------------------------------------------------------------------------------

// ISO 6709 as tzdata writes it: "±DDMM±DDDMM" or "±DDMMSS±DDDMMSS" → { lat, lon } in degrees, or null.
function parseCoordinates(text) {
    var m = /^([+-])(\d{2})(\d{2})(\d{2})?([+-])(\d{3})(\d{2})(\d{2})?$/.exec(String(text));
    if (!m)
        return null;
    var lat = +m[2] + +m[3] / 60 + (m[4] ? +m[4] / 3600 : 0);
    var lon = +m[6] + +m[7] / 60 + (m[8] ? +m[8] / 3600 : 0);
    return { lat: m[1] === "-" ? -lat : lat, lon: m[5] === "-" ? -lon : lon };
}

// "America/Argentina/Buenos_Aires" → "Buenos Aires".
function cityOf(zone) {
    var parts = String(zone).split("/");
    return parts[parts.length - 1].replace(/_/g, " ");
}

// The lines of zone.tab or zone1970.tab (same columns: countries, coordinates, zone, comment) →
// { "<zone>": { lat, lon, city } }. Comments and broken lines are skipped. `into` (optional) is a
// table to add to; a zone already there keeps its first place, so the file read first wins.
function parseZoneTab(text, into) {
    var out = into || {};
    var lines = String(text === undefined || text === null ? "" : text).split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i];
        if (line === "" || line.charAt(0) === "#")
            continue;
        var cols = line.split("\t");
        if (cols.length < 3)
            continue;
        var c = parseCoordinates(cols[1]);
        var zone = cols[2];
        if (!c || zone === "" || Object.prototype.hasOwnProperty.call(out, zone))
            continue;
        out[zone] = { lat: c.lat, lon: c.lon, city: cityOf(zone) };
    }
    return out;
}

// What $TZ or timedatectl says → a zone name, or "" if it isn't one (a POSIX rule like "EST5EDT"
// is not a place). ":America/Fortaleza" and "/usr/share/zoneinfo/America/Fortaleza" are names too.
function zoneName(text) {
    var s = String(text === undefined || text === null ? "" : text).trim();
    if (s.charAt(0) === ":")
        s = s.substring(1);
    var at = s.indexOf("zoneinfo/");
    if (at >= 0)
        s = s.substring(at + "zoneinfo/".length);
    return /^[A-Za-z][A-Za-z0-9_+\-]*(\/[A-Za-z0-9_+\-]+)*$/.test(s) && !/\d/.test(s.split("/")[0]) ? s : "";
}

// --- the sun -----------------------------------------------------------------------------------

// NOAA's solar calculator (the spreadsheet's equations, after Meeus) at Julian day `jd`:
// { decl (radians), eqtime (minutes) }. Kept over solareqns.PDF's Fourier series, which drifts by
// about a day of declination in 2026 (2 to 4 minutes at mid latitudes near the equinoxes; L004).
function solarPosition(jd) {
    var T = (jd - 2451545) / 36525;
    var L0 = (280.46646 + T * (36000.76983 + T * 0.0003032)) % 360;
    var M = 357.52911 + T * (35999.05029 - 0.0001537 * T);
    var e = 0.016708634 - T * (0.000042037 + 0.0000001267 * T);
    var C = Math.sin(rad(M)) * (1.914602 - T * (0.004817 + 0.000014 * T))
        + Math.sin(rad(2 * M)) * (0.019993 - 0.000101 * T) + Math.sin(rad(3 * M)) * 0.000289;
    var omega = 125.04 - 1934.136 * T;
    var lambda = L0 + C - 0.00569 - 0.00478 * Math.sin(rad(omega));
    var eps0 = 23 + (26 + (21.448 - T * (46.815 + T * (0.00059 - T * 0.001813))) / 60) / 60;
    var eps = eps0 + 0.00256 * Math.cos(rad(omega));
    var decl = Math.asin(Math.sin(rad(eps)) * Math.sin(rad(lambda)));
    var y = Math.pow(Math.tan(rad(eps / 2)), 2);
    var eqtime = 4 * deg(y * Math.sin(2 * rad(L0)) - 2 * e * Math.sin(rad(M))
        + 4 * e * y * Math.sin(rad(M)) * Math.cos(2 * rad(L0))
        - 0.5 * y * y * Math.sin(4 * rad(L0)) - 1.25 * e * e * Math.sin(2 * rad(M)));
    return { decl: decl, eqtime: eqtime };
}

// One event of the day y-mo-d (month from 0), sunrise (sign +1) or sunset (−1), in UTC minutes
// from 00:00 UTC of that date; or "day" / "night" when the sun doesn't cross the horizon. The
// position is taken at `utcGuess` minutes (local noon), then again at the event's own instant.
function sunEvent(lat, lon, y, mo, d, utcGuess, sign) {
    var day0 = Date.UTC(y, mo, d) / 86400000 + 2440587.5;
    var utc = utcGuess;
    var phi = rad(lat);
    for (var pass = 0; pass < 4; pass++) {
        var p = solarPosition(day0 + utc / 1440);
        var c = Math.cos(rad(ZENITH)) / (Math.cos(phi) * Math.cos(p.decl)) - Math.tan(phi) * Math.tan(p.decl);
        if (c > 1)
            return "night";
        if (c < -1)
            return "day";
        // The solar noon nearest the local noon: in a zone far from its meridian it can be on the
        // UTC day before or after.
        var noon = 720 - 4 * lon - p.eqtime;
        noon += 1440 * Math.round((utcGuess - noon) / 1440);
        utc = noon - 4 * sign * deg(Math.acos(c));
    }
    return utc;
}

// Sunrise and sunset of the local day of `date` at (lat, lon), in minutes of that local day,
// rounded to the minute: { rise, set }, or { polar: "day" | "night" }. `offsetMinutes` (optional)
// is the zone's offset from UTC that day; by default the Date's own, so summer time is right.
function sunTimes(lat, lon, date, offsetMinutes) {
    var y = date.getFullYear(), mo = date.getMonth(), d = date.getDate();
    var offset = offsetMinutes !== undefined ? offsetMinutes : -new Date(y, mo, d, 12, 0, 0).getTimezoneOffset();
    var noon = 720 - offset;
    var rise = sunEvent(lat, lon, y, mo, d, noon, 1);
    var set = sunEvent(lat, lon, y, mo, d, noon, -1);
    if (typeof rise === "string" || typeof set === "string") {
        // Both are the same answer for the day (the sun is up all day, or never comes up).
        return { polar: typeof rise === "string" ? rise : set };
    }
    return {
        rise: ((Math.round(rise + offset) % 1440) + 1440) % 1440,
        set: ((Math.round(set + offset) % 1440) + 1440) % 1440
    };
}

// --- the state ---------------------------------------------------------------------------------

// Whether minute `m` of the day is inside [from, to), passing midnight when `to` comes first.
function inside(m, from, to) {
    return from < to ? m >= from && m < to : m >= from || m < to;
}

// The state for `choice` { mode, start, end, warmth } at `now`, with `place` { lat, lon, city } or
// null (FR-054, FR-058). Returns { warm, kelvin, next, why, sunrise, sunset }:
//   kelvin  the temperature to ask for: the Warmth's when warm, 0 when the screen is normal;
//   next    "HH:MM" of the next change, only for the card ("" when none comes);
//   why     "" or the edge case: "same" (Starts at = Ends at), "noplace" (Sunset to sunrise on
//           Starts at and Ends at), "polarday", "polarnight";
//   sunrise, sunset  "HH:MM" of today in Sunset to sunrise, or "".
// `offsetMinutes` is passed to sunTimes (tests only).
function stateAt(choice, place, now, offsetMinutes) {
    var c = choice || {};
    var k = warmthKelvin[c.warmth] || warmthKelvin.medium;
    var out = { warm: false, kelvin: 0, next: "", why: "", sunrise: "", sunset: "" };
    var m = now.getHours() * 60 + now.getMinutes();
    var mode = c.mode;

    var from = -1, to = -1;
    if (mode === "on") {
        out.warm = true;
    } else if (mode === "schedule" || (mode === "sun" && !place)) {
        from = minutesOf(c.start);
        to = minutesOf(c.end);
        if (mode === "sun")
            out.why = "noplace";
        if (from < 0 || to < 0 || from === to) {
            if (from === to && from >= 0)
                out.why = mode === "sun" ? "noplace" : "same";
            from = to = -1;
        }
    } else if (mode === "sun") {
        var today = sunTimes(place.lat, place.lon, now, offsetMinutes);
        if (today.polar) {
            out.why = today.polar === "day" ? "polarday" : "polarnight";
            out.warm = today.polar === "night";
        } else {
            out.sunrise = clockText(today.rise);
            out.sunset = clockText(today.set);
            // Warm from today's sunset, and from midnight to today's sunrise.
            from = today.set;
            to = today.rise;
            if (from === to)
                from = to = -1;
        }
    }

    if (from >= 0) {
        out.warm = inside(m, from, to);
        out.next = clockText(out.warm ? to : from);
        // In Sunset to sunrise, after sunset the end is tomorrow's sunrise, not today's.
        if (mode === "sun" && place && out.warm && m >= from) {
            var t = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1, 12, 0, 0);
            var tomorrow = sunTimes(place.lat, place.lon, t, offsetMinutes);
            out.next = tomorrow.polar ? "" : clockText(tomorrow.rise);
        }
    }
    out.kelvin = out.warm ? k : 0;
    return out;
}
