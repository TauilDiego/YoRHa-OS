pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// spec 017, FR-090 (the thermal guard of Never sleep): only while Never sleep is on and the lid is closed with no
// other screen (Lid.aloneClosed), every 15 s, the machine's temperatures are read from sysfs:
//   * /sys/class/thermal/thermal_zone*/temp, with their trip_point_*_type "hot" or "critical" (trip_point_*_temp);
//   * /sys/class/hwmon/hwmon*/temp*_input, with temp*_crit.
// Each sensor's limit is the lower of 90 °C and (its hot/critical trip − 10 °C); the first sensor at or over its
// limit makes tooHot(sensor), and Lid asks logind for a suspend, on AC too. Values in millidegrees; a reading at
// or under 0 °C or over 150 °C is bogus (some drivers say 255 or -273) and skipped, and so is a trip outside
// 40..150 °C. A machine without sensors has nothing to read: the guard says so in its dump (sensors 0).
// For the lab (environment only, never in the catalog, like FR-072's YORHA_IDLE_SCALE): YORHA_THERMAL_ROOT puts
// another folder in the place of /sys (the VM has no thermal zones), and YORHA_THERMAL_LIMIT (°C) caps every limit.
// Only reads; the shell (`sh -c`) takes the root as an argument, never in its text.
Singleton {
    id: root

    readonly property string sysRoot: String(Quickshell.env("YORHA_THERMAL_ROOT") || "/sys")
    readonly property real testLimit: Number(Quickshell.env("YORHA_THERMAL_LIMIT") || 0)
    readonly property real ceiling: 90          // °C, never above
    readonly property real tripMargin: 10       // °C under the hot/critical trip
    readonly property int every: 15000

    readonly property bool watching: Lid.neverSleep && Lid.aloneClosed
    // The last reading: [{ id, kind ("zone"|"hwmon"), name, temp, limit }] in °C.
    property var sensors: []
    // The sensor nearest its limit (the smallest limit − temp), or null.
    property var nearest: null
    property bool over: false
    property double readAt: 0
    property int reads: 0
    property var lastOver: null

    signal tooHot(var sensor)

    onWatchingChanged: {
        console.info(`thermal: ${watching ? "watching (lid closed, Never sleep on), every " + every / 1000 + " s" : "not watching"}`);
        if (!watching)
            over = false;
    }
    Timer {
        interval: root.every
        repeat: true
        triggeredOnStart: true
        running: root.watching
        onTriggered: if (!reader.running) reader.running = true
    }

    function limitOf(trip: real): real {
        let l = ceiling;
        if (isFinite(trip) && trip >= 40 && trip <= 150)
            l = Math.min(l, trip - tripMargin);
        if (testLimit > 0)
            l = Math.min(l, testLimit);
        return l;
    }
    function celsius(milli: string): real {
        const n = Number(String(milli).trim());
        return String(milli).trim() !== "" && isFinite(n) ? n / 1000 : NaN;
    }
    function valid(t: real): bool {
        return isFinite(t) && t > 0 && t <= 150;
    }
    // Lines (tab separated): "zone <id> <type> <temp>", "trip <id> <hot|critical> <temp>", "hwmon <id/tempN> <name> <temp> <crit|->".
    function parse(text: string): var {
        const zones = {};
        const trips = {};
        const out = [];
        for (const line of String(text).split("\n")) {
            const f = line.split("\t");
            if (f[0] === "zone" && f.length >= 4) {
                zones[f[1]] = { name: f[2], temp: celsius(f[3]) };
            } else if (f[0] === "trip" && f.length >= 4) {
                const t = celsius(f[3]);
                if (isFinite(t) && t >= 40 && t <= 150)
                    trips[f[1]] = Math.min(trips[f[1]] ?? Infinity, t);
            } else if (f[0] === "hwmon" && f.length >= 5) {
                const t = celsius(f[3]);
                if (valid(t))
                    out.push({ id: f[1], kind: "hwmon", name: f[2], temp: t, limit: limitOf(f[4] === "-" ? NaN : celsius(f[4])) });
            }
        }
        for (const id in zones) {
            if (valid(zones[id].temp))
                out.push({ id: id, kind: "zone", name: zones[id].name, temp: zones[id].temp, limit: limitOf(trips[id] ?? NaN) });
        }
        return out;
    }
    function judge(list: var): void {
        sensors = list;
        reads++;
        readAt = Date.now();
        let near = null;
        for (const s of list) {
            if (!near || s.limit - s.temp < near.limit - near.temp)
                near = s;
        }
        nearest = near;
        const hot = list.filter(s => s.temp >= s.limit);
        over = hot.length > 0;
        if (!watching || !over)
            return;
        const s = hot.reduce((a, b) => (b.temp - b.limit > a.temp - a.limit ? b : a));
        lastOver = Object.assign({ at: readAt }, s);
        console.info(`thermal: ${s.name} (${s.id}) at ${s.temp.toFixed(1)} °C, its limit is ${s.limit.toFixed(1)} °C, with the lid closed (FR-090)`);
        tooHot(s);
    }
    readonly property string script: [
        'r="$1"; T="$(printf "\\t")"',
        'for z in "$r"/class/thermal/thermal_zone*; do',
        '  [ -r "$z/temp" ] || continue',
        '  t=$(cat "$z/temp" 2>/dev/null) || continue',
        '  id=${z##*/}',
        '  printf "zone%s%s%s%s%s%s\\n" "$T" "$id" "$T" "$(cat "$z/type" 2>/dev/null | tr "\\t" " ")" "$T" "$t"',
        '  for tt in "$z"/trip_point_*_type; do',
        '    [ -r "$tt" ] || continue',
        '    ty=$(cat "$tt" 2>/dev/null)',
        '    case "$ty" in hot|critical) printf "trip%s%s%s%s%s%s\\n" "$T" "$id" "$T" "$ty" "$T" "$(cat "${tt%_type}_temp" 2>/dev/null)" ;; esac',
        '  done',
        'done',
        'for h in "$r"/class/hwmon/hwmon*; do',
        '  n=$(cat "$h/name" 2>/dev/null | tr "\\t" " ")',
        '  for i in "$h"/temp*_input; do',
        '    [ -r "$i" ] || continue',
        '    v=$(cat "$i" 2>/dev/null) || continue',
        '    c=-; [ -r "${i%_input}_crit" ] && c=$(cat "${i%_input}_crit" 2>/dev/null); [ -n "$c" ] || c=-',
        '    k=${i##*/}',
        '    printf "hwmon%s%s%s%s%s%s%s%s\\n" "$T" "${h##*/}/${k%_input}" "$T" "$n" "$T" "$v" "$T" "$c"',
        '  done',
        'done',
        'true'
    ].join("\n")
    Process {
        id: reader
        command: ["sh", "-c", root.script, "sh", root.sysRoot]
        stdout: StdioCollector {
            onStreamFinished: root.judge(root.parse(text))
        }
    }

    function dump(): var {
        return {
            watching: watching,
            every: every,
            ceiling: ceiling,
            testLimit: testLimit > 0 ? testLimit : null,
            root: sysRoot,
            reads: reads,
            readAt: readAt,
            sensors: sensors.length,
            max: sensors.length > 0 ? Math.max(...sensors.map(s => s.temp)) : null,
            nearest: nearest,
            limit: nearest ? nearest.limit : null,
            over: over,
            lastOver: lastOver,
            list: sensors
        };
    }
}
