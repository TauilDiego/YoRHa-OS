pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking as QsNet
import "../strings"

// spec 021: the weather (contracts/servicos.md "Weather", data-model "Clima"). One request at a time for every bar,
// by curl in a Process (research R7); location Automatic (the IP chain, once per start, FR-084) or City (FR-051,
// FR-059). With the `weather` fixture domain ({ state, reading, location, results }) everything is the fixture and no
// network Process is ever started (FR-069); a fixture loaded at run time stops the real path on the spot.
//
// Real path (front D):
//   - the requests: `curl -q -sS --proto =https --max-time 10|5 -A "<Product>/<version>" --fail-with-body`, never a
//     cookie (-b/-c), never a redirect (-L); -q keeps a ~/.curlrc out. The hosts are the constants below, or the test
//     variables YORHA_WEATHER_URL / YORHA_GEOCODING_URL / YORHA_IPGEO_URLS (https, or http only from 127.0.0.1;
//     anything else is refused, never replaced by the real host) (FR-056, FR-057). YORHA_WEATHER_SCALE divides the
//     15 min and the back-off (tests only).
//   - Automatic: one round on the IP chain per start, on Locate again, and once when the network comes back if the
//     last round failed whole (Networking.connectivity None/Limited → Full, probe W4). 5 s per service, one at a
//     time; the first good answer wins and replaces the saved location; all failing, the saved one ("cache").
//   - the forecast: every 15 min, right after a location is found or chosen, the units change or Weather is turned
//     on; a failure waits 1, 2, 4, 8 min, then 15 (FR-053). One WARN per run of failures (the checks mark it
//     expected-warn), one INFO line when it comes back.
//   - weather.json in the state folder: { version: 1, city, ipLocation, reading }. `city` is only ever written by
//     chooseCity (FR-051); the IP's location is kept apart and never writes it.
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
        : real.state
    // { temp, unit, code, isDay, icon, feels, at, atMs, daily: [{ code, max, min }] × 4 } or null
    readonly property var reading: !enabled ? null
        : fixture ? (f.reading && typeof f.reading === "object" ? normalized(f.reading) : null)
        : (real.readingHere ? normalized(real.readingHere) : null)
    // { mode, source, name, region, country, lat, lon, timezone, at } or null
    readonly property var location: fixture ? (f.location && typeof f.location === "object" ? f.location : null) : real.location
    // The city chosen in City (kept while Location is Automatic, FR-059), or null. With the fixture: its location
    // when that is a city.
    readonly property var city: fixture ? (location?.mode === "city" ? location : null) : real.city
    property int ipRequests: 0
    property bool searching: false
    readonly property var results: fixture && Array.isArray(f.results) ? f.results.slice(0, 10) : real.results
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
        const atMs = Number(r.atMs ?? 0);
        return {
            temp: roundTemp(Number(r.temp ?? 0)), unit: String(r.unit ?? units), code: code, isDay: isDay,
            icon: String(r.icon ?? iconOf(code, isDay)), feels: roundTemp(Number(r.feels ?? r.temp ?? 0)),
            at: atMs > 0 ? Qt.formatTime(new Date(atMs), "HH:mm") : String(r.at ?? ""), atMs: atMs,
            daily: Array.isArray(r.daily) ? r.daily.slice(0, 4).map(d => ({ code: Number(d.code ?? 3), max: roundTemp(Number(d.max ?? 0)),
                                                                               min: roundTemp(Number(d.min ?? 0)) })) : []
        };
    }
    // Whole hours since the reading (the "Updated N h ago" of a stale value). Without an epoch (a fixture's "HH:mm"),
    // from the time of day.
    function ageHours(): int {
        const r = reading;
        if (!r)
            return 0;
        if (r.atMs > 0)
            return Math.max(0, Math.floor((real.nowMs - r.atMs) / 3600000));
        const m = /^(\d{1,2}):(\d{2})$/.exec(r.at);
        if (!m)
            return 1;
        const now = new Date(real.nowMs);
        const mins = (now.getHours() * 60 + now.getMinutes()) - (Number(m[1]) * 60 + Number(m[2]));
        return Math.max(1, Math.floor(((mins + 1440) % 1440) / 60));
    }
    // "Porto Alegre, BR" (the Location row, the tooltip, the DATE's footer)
    function placeName(l: var): string {
        if (!l)
            return "";
        const name = String(l.name ?? "") || String(l.region ?? "");
        const country = String(l.country ?? "");
        if (name !== "")
            return country !== "" && country !== name ? `${name}, ${country}` : name;
        return isFinite(Number(l.lat)) && isFinite(Number(l.lon)) ? `${Number(l.lat).toFixed(2)}, ${Number(l.lon).toFixed(2)}` : "";
    }

    function locateAgain(): string {
        if (fixture) return "fixture";
        if (!enabled) return "off";
        if (mode !== "auto") return "not automatic";
        if (real.roundRunning) return "busy";
        real.locate();
        return "ok";
    }
    function search(name: string): string {
        if (fixture) return "fixture";
        if (!enabled) return "off";
        const q = String(name ?? "").trim();
        if (q === "") return "empty";
        real.search(q);
        return "ok";
    }
    function chooseCity(index: int): string {
        if (fixture) return "fixture";
        return real.choose(index);
    }
    function refresh(): string {
        if (fixture) return "fixture";
        if (!enabled) return "off";
        if (!real.placeNow()) return "no location";
        real.requestForecast(true);
        return "ok";
    }

    function dump(): var {
        return {
            state: state, icon: reading?.icon ?? "", temp: reading ? reading.temp : null, unit: reading?.unit ?? units,
            feels: reading ? reading.feels : null, code: reading ? reading.code : null,
            city: placeName(location), updated: reading?.at ?? "", fixture: fixture, enabled: enabled, units: units,
            location: { mode: location?.mode ?? mode, source: location?.source ?? "", name: location?.name ?? "",
                        place: placeName(location), ipRequests: ipRequests },
            chosenCity: city ? placeName(city) : "",
            searching: searching, results: results.map(r => placeName(r)), lastError: lastError,
            busy: fixture ? "" : (real.job?.kind ?? ""), queued: fixture ? 0 : real.queue.length,
            failures: fixture ? 0 : real.failures, roundRunning: fixture ? false : real.roundRunning,
            lastRoundFailed: fixture ? false : real.lastRoundFailed,
            nextInMs: fixture || !forecastTimer.running ? -1 : Math.max(0, real.nextAt - Date.now())
        };
    }

    onFixtureChanged: fixture ? real.stop() : real.begin(false)
    onEnabledChanged: enabled ? real.begin(true) : real.stop()   // FR-050: turned on → a forecast at once
    // the saved city, place and reading right away (the dump, the Location row), before the first request
    Component.onCompleted: if (!fixture) real.load()
    onUnitsChanged: real.requestForecast(true)
    onModeChanged: {
        if (!real.started)
            return;
        if (mode === "auto")
            real.locate();                       // data-model: Location → Automatic, a new round; City stays saved
        else
            real.requestForecast(true);
    }

    // --- the real path ---------------------------------------------------------------------------------------
    QtObject {
        id: real

        readonly property var defaultChain: ["https://ipwho.is/", "https://ipinfo.io/json"]
        readonly property var knownServices: ["ipwho.is", "ipinfo.io", "ipapi.co"]
        readonly property real scale: {
            const v = Number(Quickshell.env("YORHA_WEATHER_SCALE") || "1");
            return isFinite(v) && v > 0 ? v : 1;
        }
        readonly property string userAgent: `${String(Product.pretty).replace(/\s+/g, "-")}/${Updater.versionLabel}`

        property bool started: false             // the first begin() ran (after the bar came up)
        property bool loaded: false              // weather.json read
        property var city: null                  // { name, region, country, lat, lon, timezone, atMs }
        property var ipLocation: null            // { name, region, country, lat, lon, timezone, source, atMs }
        property bool ipFresh: false             // ipLocation came from a round of this start
        property var stored: null                // the last reading: { temp, unit, code, isDay, feels, atMs, daily, lat, lon }
        property var results: []
        property real nowMs: Date.now()

        property bool roundRunning: false
        property bool roundTried: false          // a round ran (or runs) in this start
        property bool lastRoundFailed: false
        property int roundIndex: 0
        property bool ipWarned: false
        property int failures: 0                 // forecasts failed in a row
        property bool forecastWarned: false
        property real nextAt: 0

        property var queue: []                   // jobs waiting: { kind: ip|forecast|search, url, timeout, … }
        property var job: null                   // the one running
        property int exitCode: -1
        property bool outRead: false
        property bool errRead: false

        readonly property var here: placeNow()
        // The place in use, read fresh: change handlers (Location, units) can run before the bindings above follow.
        function placeNow(): var {
            return root.mode === "city" ? city : ipLocation;
        }
        function readingAt(l: var): var {
            return stored && l && Math.abs(Number(stored.lat) - Number(l.lat)) < 0.01 && Math.abs(Number(stored.lon) - Number(l.lon)) < 0.01 ? stored : null;
        }
        readonly property var location: here ? Object.assign({}, here, {
            mode: root.mode,
            source: root.mode === "city" ? "city" : (ipFresh ? String(ipLocation.source ?? "") : "cache"),
            at: here.atMs ? new Date(here.atMs).toISOString() : ""
        }) : null
        // the saved reading, only for the location in use
        readonly property var readingHere: readingAt(here)
        readonly property string state: !here ? (root.mode === "auto" && (roundRunning || !roundTried) && !lastRoundFailed ? "locating" : "no-location")
            : !readingHere ? "no-data"
            : nowMs - Number(readingHere.atMs) >= 3600000 ? "stale" : "ok"

        // --- the hosts (FR-056, FR-057) ---
        function testUrl(name: string, fallback: string): string {
            const v = String(Quickshell.env(name) || "").trim();
            return v === "" ? fallback : (urlOk(v) ? v : "");
        }
        function urlOk(u: string): bool {
            return /^https:\/\/[^\s?#]+$/.test(u) || /^http:\/\/127\.0\.0\.1(:\d+)?\/[^\s?#]*$/.test(u);
        }
        readonly property string forecastBase: testUrl("YORHA_WEATHER_URL", "https://api.open-meteo.com/v1/forecast")
        readonly property string geocodingBase: testUrl("YORHA_GEOCODING_URL", "https://geocoding-api.open-meteo.com/v1/search")
        readonly property var chain: {
            const v = String(Quickshell.env("YORHA_IPGEO_URLS") || "").trim();
            return v === "" ? defaultChain : v.split(/\s+/).filter(u => urlOk(u));
        }
        function serviceOf(u: string): string {
            const m = /^https?:\/\/([^\/:]+)(?::\d+)?(\/.*)?$/.exec(u);
            if (!m)
                return "";
            const last = String(m[2] ?? "").split("/").filter(p => p !== "").pop() ?? "";
            return knownServices.includes(last) ? last : m[1];
        }

        // --- the queue: one request at a time for every bar ---
        function enqueue(j: var): void {
            if (root.fixture || !root.enabled)
                return;
            if (j.kind === "forecast" && (job?.kind === "forecast" || queue.some(q => q.kind === "forecast")))
                return;                          // one is coming already
            queue = queue.concat([j]);
            pump();
        }
        function pump(): void {
            if (job || queue.length === 0 || root.fixture || !root.enabled)
                return;
            const j = queue[0];
            queue = queue.slice(1);
            if (j.url === "") {                  // a test variable that isn't allowed: nothing leaves the PC
                job = j;
                finish(-1, "", "refused url");
                return;
            }
            job = j;
            exitCode = -1;
            outRead = false;
            errRead = false;
            if (j.kind === "ip")
                root.ipRequests++;
            proc.command = ["curl", "-q", "-sS", "--proto", j.url.startsWith("http://") ? "=http" : "=https",
                            "--max-time", String(j.timeout), "-A", userAgent, "--fail-with-body",
                            "-w", "\n%{http_code}", j.url];
            proc.running = true;
        }
        function part(): void {
            if (exitCode < 0 || !outRead || !errRead || !job)
                return;
            finish(exitCode, String(out.text ?? ""), String(err.text ?? "").trim());
        }
        function finish(code: int, text: string, why: string): void {
            const j = job;
            job = null;
            const nl = text.lastIndexOf("\n");
            const http = nl >= 0 ? Number(text.slice(nl + 1)) : 0;
            const body = nl >= 0 ? text.slice(0, nl) : text;
            let data = null;
            if (code === 0 && http === 200) {
                try {
                    data = JSON.parse(body);
                } catch (e) {
                    data = null;
                }
            }
            const reason = code === 0 && http === 200 ? (data === null ? "bad JSON" : "")
                : why !== "" ? why.split("\n")[0] : http > 0 ? `HTTP ${http}` : `curl exit ${code}`;
            if (j && !j.cancelled && !root.fixture && root.enabled) {
                if (j.kind === "ip")
                    ipDone(j, data, reason);
                else if (j.kind === "forecast")
                    forecastDone(j, data, reason);
                else if (j.kind === "search")
                    searchDone(j, data, reason);
            }
            Qt.callLater(pump);
        }
        function stop(): void {
            queue = [];
            if (job)
                job.cancelled = true;
            if (proc.running)
                proc.running = false;
            forecastTimer.stop();
            roundRunning = false;
            root.searching = false;
        }

        // --- start ---
        function load(): void {
            if (loaded)
                return;
            loaded = true;
            try {
                const o = JSON.parse(stateFile.text() || "{}");
                city = validPlace(o.city) ? o.city : null;
                ipLocation = validPlace(o.ipLocation) ? o.ipLocation : null;
                stored = o.reading && typeof o.reading === "object" && isFinite(Number(o.reading.temp)) && Number(o.reading.atMs) > 0 ? o.reading : null;
            } catch (e) {
                city = null;
                ipLocation = null;
                stored = null;
            }
        }
        function validPlace(p: var): bool {
            return !!p && typeof p === "object" && typeof p.lat === "number" && typeof p.lon === "number"
                && p.lat >= -90 && p.lat <= 90 && p.lon >= -180 && p.lon <= 180;
        }
        // now: ask for the forecast even when the saved one is younger than 15 min (Weather turned on, FR-050)
        function begin(now: bool): void {
            if (root.fixture || !startTimer.fired)
                return;
            load();
            started = true;
            nowMs = Date.now();
            if (!root.enabled)
                return;
            if (root.mode === "auto" && !roundTried)
                locate();
            else
                requestForecast(now);
        }
        function save(): bool {
            if (root.fixture)
                return false;
            stateFile.setText(JSON.stringify({ version: 1, city: city, ipLocation: ipLocation, reading: stored }, null, 2) + "\n");
            return true;
        }

        // --- Automatic: the IP chain (FR-084) ---
        function locate(): void {
            if (root.fixture || !root.enabled || root.mode !== "auto" || roundRunning)
                return;
            roundRunning = true;
            roundTried = true;
            roundIndex = 0;
            nextIp();
        }
        function nextIp(): void {
            if (roundIndex >= chain.length) {
                roundFailed();
                return;
            }
            const u = chain[roundIndex];
            enqueue({ kind: "ip", url: u, service: serviceOf(u), timeout: 5 });
        }
        function parseIp(svc: string, o: var): var {
            if (!o || typeof o !== "object")
                return null;
            let lat = NaN, lon = NaN, name = "", region = "", country = "", tz = "";
            const num = v => typeof v === "number" ? v : typeof v === "string" && v.trim() !== "" ? Number(v) : NaN;
            if (svc === "ipwho.is") {
                if (o.success === false)
                    return null;
                lat = num(o.latitude); lon = num(o.longitude);
                name = o.city; region = o.region; country = o.country_code || o.country;
                tz = typeof o.timezone === "string" ? o.timezone : o.timezone?.id;
            } else if (svc === "ipinfo.io") {
                const p = String(o.loc ?? "").split(",");
                if (p.length === 2) {
                    lat = num(p[0]); lon = num(p[1]);
                }
                name = o.city; region = o.region; country = o.country; tz = o.timezone;
            } else if (svc === "ipapi.co") {
                if (o.error === true)
                    return null;
                lat = num(o.latitude); lon = num(o.longitude);
                name = o.city; region = o.region; country = o.country_code || o.country_name; tz = o.timezone;
            } else {
                return null;
            }
            if (!isFinite(lat) || !isFinite(lon) || lat < -90 || lat > 90 || lon < -180 || lon > 180)
                return null;
            return { name: String(name ?? ""), region: String(region ?? ""), country: String(country ?? ""), lat: lat, lon: lon,
                     timezone: String(tz ?? ""), source: svc, atMs: Date.now() };
        }
        function ipDone(j: var, data: var, reason: string): void {
            const loc = reason === "" ? parseIp(j.service, data) : null;
            if (!loc) {
                roundIndex++;
                nextIp();
                return;
            }
            const moved = !ipLocation || Math.abs(ipLocation.lat - loc.lat) >= 0.01 || Math.abs(ipLocation.lon - loc.lon) >= 0.01;
            ipLocation = loc;
            ipFresh = true;
            roundRunning = false;
            lastRoundFailed = false;
            if (ipWarned)
                console.info(`Weather: the location service answered again (${loc.source})`);
            ipWarned = false;
            save();
            requestForecast(moved);
        }
        function roundFailed(): void {
            roundRunning = false;
            lastRoundFailed = true;
            if (!ipWarned)
                console.warn(`Weather: no location service answered (${chain.length} tried); ${ipLocation ? "using the saved location" : "no location"}`);
            ipWarned = true;
            if (ipLocation)
                requestForecast(false);
        }

        // --- the forecast (FR-050, FR-053, FR-054) ---
        function minutes(m: real): int {
            return Math.max(50, Math.round(m * 60000 / scale));
        }
        function schedule(ms: int): void {
            nextAt = Date.now() + ms;
            forecastTimer.interval = ms;
            forecastTimer.restart();
        }
        // now: ask right away; otherwise a reading younger than 15 min just waits for its turn
        function requestForecast(now: bool): void {
            if (root.fixture || !root.enabled || !started)
                return;
            const l = placeNow();
            if (!l || (root.mode === "auto" && roundRunning))
                return;
            nowMs = Date.now();
            const r = readingAt(l);
            if (!now && r && r.unit === root.units && failures === 0) {
                const age = nowMs - Number(r.atMs);
                if (age >= 0 && age < minutes(15)) {
                    schedule(minutes(15) - age);
                    return;
                }
            }
            forecastTimer.stop();
            const u = forecastBase === "" ? "" : forecastBase
                + `?latitude=${Number(l.lat).toFixed(2)}&longitude=${Number(l.lon).toFixed(2)}`
                + "&current=temperature_2m,weather_code,is_day,apparent_temperature"
                + "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=4&timezone=auto"
                + `&temperature_unit=${root.units === "F" ? "fahrenheit" : "celsius"}`;
            enqueue({ kind: "forecast", url: u, timeout: 10, unit: root.units, lat: Number(l.lat), lon: Number(l.lon) });
        }
        function parseForecast(o: var, unit: string, lat: real, lon: real): var {
            const c = o?.current, d = o?.daily;
            if (!c || !d || typeof c !== "object" || typeof d !== "object")
                return null;
            const t = c.temperature_2m, code = c.weather_code;
            if (typeof t !== "number" || !isFinite(t) || typeof code !== "number")
                return null;
            const celsius = unit === "F" ? (t - 32) * 5 / 9 : t;
            if (celsius < -90 || celsius > 60)
                return null;
            const codes = d.weather_code, maxs = d.temperature_2m_max, mins = d.temperature_2m_min;
            if (!Array.isArray(codes) || !Array.isArray(maxs) || !Array.isArray(mins) || codes.length === 0)
                return null;
            const daily = [];
            for (let i = 0; i < Math.min(4, codes.length); i++) {
                if (typeof codes[i] !== "number" || typeof maxs[i] !== "number" || typeof mins[i] !== "number")
                    return null;
                daily.push({ code: codes[i], max: maxs[i], min: mins[i] });
            }
            return { temp: t, unit: unit, code: code, isDay: c.is_day !== 0 && c.is_day !== false,
                     feels: typeof c.apparent_temperature === "number" ? c.apparent_temperature : t,
                     atMs: Date.now(), daily: daily, lat: lat, lon: lon };
        }
        function forecastDone(j: var, data: var, reason: string): void {
            const l = placeNow();
            if (!l || j.unit !== root.units || Math.abs(j.lat - l.lat) >= 0.01 || Math.abs(j.lon - l.lon) >= 0.01) {
                requestForecast(true);           // asked for something that changed meanwhile
                return;
            }
            const r = reason === "" ? parseForecast(data, j.unit, j.lat, j.lon) : null;
            if (!r) {
                failures++;
                if (!forecastWarned)
                    console.warn(`Weather: the forecast failed (${reason || "unexpected answer"}); keeping the last value, trying again with a growing wait`);
                forecastWarned = true;
                schedule(minutes([1, 2, 4, 8, 15][Math.min(failures, 5) - 1]));
                return;
            }
            stored = r;
            nowMs = Date.now();
            if (forecastWarned)
                console.info("Weather: the forecast is back");
            forecastWarned = false;
            failures = 0;
            save();
            schedule(minutes(15));
        }

        // --- City (FR-051) ---
        function search(q: string): void {
            root.searching = true;
            root.lastError = "";
            results = [];
            const u = geocodingBase === "" ? "" : geocodingBase + `?name=${encodeURIComponent(q)}&count=10&language=en&format=json`;
            queue = queue.filter(x => x.kind !== "search");
            enqueue({ kind: "search", url: u, timeout: 10, query: q });
        }
        function searchDone(j: var, data: var, reason: string): void {
            root.searching = false;
            if (reason !== "") {
                root.lastError = Strings.weather.searchFailed ?? Strings.weather.noResults;
                return;
            }
            const list = Array.isArray(data?.results) ? data.results : [];
            results = list.filter(r => r && typeof r.latitude === "number" && typeof r.longitude === "number"
                                       && Math.abs(r.latitude) <= 90 && Math.abs(r.longitude) <= 180)
                .slice(0, 10).map(r => ({
                    name: String(r.name ?? ""), region: String(r.admin1 ?? ""), country: String(r.country_code || r.country || ""),
                    countryName: String(r.country ?? ""), lat: r.latitude, lon: r.longitude, timezone: String(r.timezone ?? "")
                }));
            if (results.length === 0)
                root.lastError = Strings.weather.noResults;
        }
        function choose(index: int): string {
            const r = results[index];
            if (!r)
                return "no such result";
            city = { name: r.name, region: r.region, country: r.country, lat: r.lat, lon: r.lon, timezone: r.timezone, atMs: Date.now() };
            root.lastError = "";
            pendingChoice = true;
            save();
            const e = Settings.setKey("weather.location", "city");
            if (e !== "")
                root.lastError = e;
            requestForecast(true);
            return "ok";
        }
        property bool pendingChoice: false

        // --- the network came back (R8, probe W4) ---
        readonly property int conn: !root.fixture && root.enabled && Network.available && !Network.fixture ? QsNet.Networking.connectivity : -1
        property int lastConn: -1
        onConnChanged: {
            const back = conn === QsNet.NetworkConnectivity.Full && (lastConn === QsNet.NetworkConnectivity.None || lastConn === QsNet.NetworkConnectivity.Limited);
            lastConn = conn;
            if (!back || !started)
                return;
            if (root.mode === "auto" && lastRoundFailed && !roundRunning)
                locate();
            else if (failures > 0)
                requestForecast(true);
        }
    }

    Process {
        id: proc
        environment: Product.plainEnv
        stdout: StdioCollector {
            id: out
            onStreamFinished: {
                real.outRead = true;
                real.part();
            }
        }
        stderr: StdioCollector {
            id: err
            onStreamFinished: {
                real.errRead = true;
                real.part();
            }
        }
        onExited: code => {
            real.exitCode = code;
            real.part();
        }
    }
    FileView {
        id: stateFile
        path: Product.statePath("weather.json")
        blockLoading: true
        printErrors: false                       // no file before the first location or city
        atomicWrites: true
        onSaved: real.pendingChoice = false
        onSaveFailed: {
            if (real.pendingChoice)
                root.lastError = Strings.weather.saveFailed;
            real.pendingChoice = false;
        }
    }
    Timer {
        id: forecastTimer
        onTriggered: real.requestForecast(true)
    }
    // Stale after 1 h (FR-053): the clock the state reads, ticking only while there is a reading to age.
    Timer {
        interval: 30000
        repeat: true
        running: !root.fixture && root.enabled && real.stored !== null
        onTriggered: real.nowMs = Date.now()
    }
    // After the bar came up (FR-084: "depois que a barra aparece").
    Timer {
        id: startTimer
        property bool fired: false
        interval: 300
        running: true
        onTriggered: {
            fired = true;
            real.begin(false);
        }
    }
}
