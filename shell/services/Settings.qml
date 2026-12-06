pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../strings"

// User settings: managed defaults (config/defaults.json) overridden key by key by the user's
// $XDG_CONFIG_HOME/<name>/shell.json. Updates never touch the user file (constitution III).
Singleton {
    id: root

    // spec 019 (FR-032, FR-033): SYSTEM › Appearance changes these two live and saves them, which wins
    // over the config (keys below). A value of shell.json in range and off the menu's list still counts.
    readonly property real uiScale: valueOf("shell.uiScale")
    readonly property int barHeight: valueOf("shell.barHeight")
    // The vignette, the background's motion and Reduce motion (spec 013 FR-016: every effect goes
    // straight to its final state). From shell.json / defaults.json; SYSTEM › Appearance changes
    // them live and saves them (keys below, "shell.<key>"), which wins over the config.
    readonly property bool vignette: valueOf("shell.vignette")
    readonly property bool wallpaperMotion: valueOf("shell.wallpaperMotion")
    readonly property bool reduceMotion: valueOf("shell.reduceMotion")

    readonly property var defaults: parse(defaultsFile.text(), "defaults.json") ?? ({ uiScale: 1.0, barHeight: 68, vignette: true, wallpaperMotion: true, reduceMotion: false, barContrast: "normal", terminal: ["kitty"] })
    // spec 019 (FR-041): the user's file as it is, before the merge. FileWins compares only this.
    // Set when a read ends, with userFileRead: "ok", "missing" (FileNotFound: no keys, which counts
    // as an edit) or "unreadable" (no permission, invalid JSON, JSON that isn't an object: nothing
    // is compared, FR-042). `user` is {} when there's nothing usable, as before.
    property var user: ({})
    signal userFileRead(string state)
    property bool userFileMissing: false
    function readUser(): void {
        const text = userFile.text();
        const d = parse(text, userFile.path);
        const usable = d !== null && typeof d === "object" && !Array.isArray(d);
        if (d !== null && !usable)
            console.warn(`settings: ${userFile.path} is not a JSON object, ignoring it`);
        user = usable ? d : {};
        userFileMissing = false;
        userFileRead(usable ? "ok" : "unreadable");
    }
    function rereadUser(): void {
        userFile.reload();
    }
    function userReadFailed(error: int): void {
        user = {};
        userFileMissing = error === FileViewError.FileNotFound;
        userFileRead(userFileMissing ? "missing" : "unreadable");
    }
    readonly property var merged: Object.assign({}, defaults, user)

    readonly property string userPath: Product.configPath("shell.json")

    function parse(text, name) {
        if (!text)
            return null;
        try {
            return JSON.parse(text);
        } catch (e) {
            console.warn(`settings: ${name} is not valid JSON, ignoring it (${e})`);
            return null;
        }
    }

    // --- spec 004: wallpaper (research R12) ---------------------------------------------------
    // The picture folder (`~` expanded), the transition and the camouflage's fine-tuning. A value
    // out of range falls back to the default with a warning. The wallpaper's own state (what is
    // applied, the last transition picked) lives in WallpaperStore, never in the user's config.
    readonly property string wallpaperFolder: {
        const v = typeof merged.wallpaperFolder === "string" && merged.wallpaperFolder !== ""
            ? merged.wallpaperFolder : (defaults.wallpaperFolder ?? "~/Pictures/Wallpapers");
        return v.startsWith("~/") ? Quickshell.env("HOME") + v.slice(1) : v;
    }
    readonly property var transitionKinds: ["camouflage", "wipe", "tiles", "crossfade"]
    readonly property string wallpaperTransition: {
        const v = merged.wallpaperTransition;
        if (transitionKinds.includes(v))
            return v;
        if (v !== undefined)
            console.warn(`settings: wallpaperTransition must be one of ${transitionKinds.join(", ")}, using the default`);
        return transitionKinds.includes(defaults.wallpaperTransition) ? defaults.wallpaperTransition : "camouflage";
    }
    // { cell, trail, glitch }, key by key: the user's value when valid, else the default.
    readonly property var camouflage: {
        const d = Object.assign({ cell: 24, trail: 2600, glitch: 2 }, defaults.camouflage ?? {});
        const u = merged.camouflage && typeof merged.camouflage === "object" ? merged.camouflage : {};
        const out = {};
        for (const k of ["cell", "trail", "glitch"]) {
            const err = u[k] === undefined ? "" : camouflageError(k, u[k]);
            if (err)
                console.warn(`settings: camouflage.${err}, using the default`);
            out[k] = u[k] !== undefined && !err ? u[k] : d[k];
        }
        return out;
    }

    // "" when `value` is valid for camouflage key `key`, else what is wrong (data-model.md).
    function camouflageError(key: string, value: var): string {
        if (key === "cell" && ![16, 24, 32].includes(value))
            return "cell must be 16, 24 or 32";
        if (key === "trail" && !(Number.isInteger(value) && value >= 400 && value <= 4000))
            return "trail must be a whole number of ms between 400 and 4000";
        if (key === "glitch" && ![0, 1, 2].includes(value))
            return "glitch must be 0, 1 or 2";
        return "";
    }
    // --- end spec 004 ----------------------------------------------------------------------------

    // --- 004 acabamento: the top bar's contrast ---------------------------------------------------
    // "normal" (the approved palettes) or "high" (a darker ink and a paper plate behind the texts
    // over paper, a heavier clock), from shell.json / defaults.json. The settings pop-up
    // (Appearance › Bar contrast) changes it live and saves it in SettingsState ("shell.barContrast"),
    // which wins over the config; its reset goes back to the configured value.
    readonly property var barContrastLevels: ["normal", "high"]
    readonly property string barContrastSaved: String(SettingsState.get("shell.barContrast", ""))
    readonly property string barContrastConfigured: {
        const v = merged.barContrast;
        if (barContrastLevels.includes(v))
            return v;
        if (v !== undefined)
            console.warn(`settings: barContrast must be one of ${barContrastLevels.join(", ")}, using the default`);
        return barContrastLevels.includes(defaults.barContrast) ? defaults.barContrast : "normal";
    }
    readonly property string barContrast: barContrastLevels.includes(barContrastSaved) ? barContrastSaved : barContrastConfigured

    // The shell settings the settings pop-up changes live: an option with `"setting": key` in the
    // catalog is a choice over these values, in this order (spec 013: or a toggle, over [true, false]).
    function levelsOf(key: string): var {
        if (key === "barContrast")
            return barContrastLevels;
        const k = keyOf(key);
        if (k && keys[k].type === "choice")
            return keys[k].values;
        if (k && keys[k].type === "bool")
            return [true, false];
        if (k && keys[k].type === "levels")
            return levelsWithCurrent(k);
        return [];
    }
    // spec 019 (FR-033): a "levels" key takes any number in its range, and a value off the menu's
    // list (shell.json's 1.2) joins the list, in order, while it is the one in use.
    function levelsWithCurrent(key: string): var {
        const t = keys[key];
        const v = valueOf(key);
        return t.levels.includes(v) ? t.levels : t.levels.concat([v]).sort((a, b) => a - b);
    }
    // The texts of a "levels" key's levels, in the same order ("110%", "68 px").
    function labelsOf(key: string): var {
        const k = keyOf(key);
        return k && keys[k].type === "levels" ? levelsOf(k).map(v => levelLabel(k, v)) : [];
    }
    function levelLabel(key: string, v: var): string {
        const S = Strings.settings.sys;
        return keys[key].unit === "%" ? S.scaleUnit.arg(Math.round(v * 100)) : S.pxUnit.arg(v);
    }
    function levelOf(key: string): var {
        if (key === "barContrast")
            return barContrast;
        const k = keyOf(key);
        return k ? valueOf(k) : "";
    }
    // Save `level` for `key` (SettingsState, "shell.<key>"); "" goes back to shell.json / defaults.
    function setLevel(key: string, level: var): void {
        if (key !== "barContrast" && keyOf(key)) {
            setKey(keyOf(key), level === "" ? null : level);
            return;
        }
        if (levelsOf(key).includes(level))
            SettingsState.set("shell." + key, level);
        else
            SettingsState.remove("shell." + key);
    }
    // --- end 004 acabamento ------------------------------------------------------------------------

    // --- spec 013: the menus' presentation, the sounds and the keyboard layouts (data-model.md) ----
    // Each key: its type and the default when neither SettingsState (what the menus saved) nor
    // shell.json / defaults.json (`menuPresentation`, `sound.<x>`, `kbLayouts`) give a valid value.
    // A catalog option binds to one with "setting": "<key>" (the "shell." prefix may be left out).
    //   input.kbLayouts: [] = the compositor's layout as it is (the Keyboard › Layouts option fills it).
    readonly property var keys: ({
        "shell.menuPresentation": { type: "choice", values: ["floating", "fullscreen"], fallback: "floating", config: ["menuPresentation"] },
        // U13 (audit D-02): Appearance's toggles, bound to what the shell already does with them
        "shell.vignette": { type: "bool", fallback: true, config: ["vignette"] },
        "shell.wallpaperMotion": { type: "bool", fallback: true, config: ["wallpaperMotion"] },
        "shell.reduceMotion": { type: "bool", fallback: false, config: ["reduceMotion"] },
        // spec 019 (FR-032, FR-033): a number in a range, with the menu's levels; a value of shell.json
        // off the list still counts and shows (levelsOf). `uiScale` and `barHeight`, above, read these.
        "shell.uiScale": { type: "levels", levels: [0.9, 1, 1.1, 1.25], min: 0.5, max: 3, unit: "%", fallback: 1, config: ["uiScale"] },
        "shell.barHeight": { type: "levels", levels: [40, 50, 68, 80], min: 28, max: 96, integer: true, unit: "px", fallback: 68, config: ["barHeight"] },
        "sound.ui": { type: "bool", fallback: true, config: ["sound", "ui"] },
        "sound.volume": { type: "int", min: 0, max: 100, fallback: 40, config: ["sound", "volume"] },
        "sound.folder": { type: "string", fallback: "", config: ["sound", "folder"] },
        "sound.bootLogin": { type: "bool", fallback: true, config: ["sound", "bootLogin"] },
        "input.kbLayouts": { type: "layouts", fallback: [], config: ["kbLayouts"] },
        // spec 015 (contracts/sinal.md): how a newer version stays on screen, and the automatic check
        "updates.sign": { type: "choice", values: ["bar", "menu", "both", "login", "off"], fallback: "both", config: ["updates", "sign"] },
        "updates.autoCheck": { type: "bool", fallback: true, config: ["updates", "autoCheck"] },
        // spec 017 (data-model.md, FR-030, FR-064): SYSTEM › Power's rows of idle time and the lock screen.
        // Suspend after's default is decided once, on the first start (FR-066, `firstRun` below).
        "power.screenOff": { type: "choice", values: ["1m", "2m", "5m", "10m", "15m", "30m", "never"], fallback: "5m", config: ["power", "screenOff"] },
        "power.lockAfter": { type: "choice", values: ["1m", "2m", "5m", "10m", "15m", "30m", "never"], fallback: "5m", config: ["power", "lockAfter"] },
        "power.suspendAfter": { type: "choice", values: ["5m", "10m", "15m", "30m", "60m", "never"], fallback: "15m", firstRun: "firstRun.power.suspendAfter", config: ["power", "suspendAfter"] },
        "power.lockBeforeSuspend": { type: "bool", fallback: true, config: ["power", "lockBeforeSuspend"] },
        // amendment of 12.11 (FR-079): Never sleep; idle time and the lid never suspend while it is on
        "power.neverSleep": { type: "bool", fallback: false, config: ["power", "neverSleep"] },
        "lock.clock": { type: "choice", values: ["big", "small", "none"], fallback: "big", config: ["lock", "clock"] },
        "lock.info": { type: "choice", values: ["recommended", "minimum", "none"], fallback: "recommended", config: ["lock", "info"] },
        // spec 021 (contracts/catalogo.md): SYSTEM › Top bar. Defaults only the first time (FR-074).
        "bar.windowTitle": { type: "bool", fallback: true, config: ["bar", "windowTitle"] },
        "bar.tray": { type: "bool", fallback: true, config: ["bar", "tray"] },
        "bar.trayIcons": { type: "choice", values: ["ink", "color"], fallback: "ink", config: ["bar", "trayIcons"] },
        "bar.popupOpenOn": { type: "choice", values: ["click", "hover"], fallback: "click", config: ["bar", "popupOpenOn"] },
        "bar.popupTriangles": { type: "choice", values: ["half", "menu"], fallback: "half", config: ["bar", "popupTriangles"] },
        "bar.popupPace": { type: "choice", values: ["proportional", "menu", "direct"], fallback: "proportional", config: ["bar", "popupPace"] },
        "weather.enabled": { type: "bool", fallback: true, config: ["weather", "enabled"] },
        "weather.location": { type: "choice", values: ["auto", "city"], fallback: "auto", config: ["weather", "location"] },
        "weather.units": { type: "choice", values: ["c", "f"], fallback: "c", config: ["weather", "units"] }
    })
    // spec 017 (FR-066): a key's default. A key with `firstRun` takes the value decided on the first start
    // and kept in SettingsState under that name, so an update that changes the default changes nothing
    // for whoever installed before. (settings reset clears "settings." and the keys, never "firstRun.".)
    function fallbackOf(key: string): var {
        const t = keys[key];
        if (!t?.firstRun)
            return t?.fallback;
        const v = SettingsState.get(t.firstRun, undefined);
        return t.values.includes(v) ? v : t.fallback;
    }
    // The key of the table for `key` or "shell." + `key`, or "".
    function keyOf(key: string): string {
        return keys[key] ? key : keys["shell." + key] ? "shell." + key : "";
    }
    // Is `v` a value of `key`? (layouts: XKB layout names, e.g. "us", "br"; an empty list is the default only)
    function validKey(key: string, v: var): bool {
        const t = keys[key];
        switch (t?.type) {
        case "choice":
            return t.values.includes(v);
        case "bool":
            return typeof v === "boolean";
        case "int":
            return Number.isInteger(v) && v >= t.min && v <= t.max;
        case "string":
            return typeof v === "string";
        case "layouts":
            return Array.isArray(v) && v.length > 0 && v.every(x => typeof x === "string" && /^[a-z]{2,8}$/.test(x));
        case "levels":
            return typeof v === "number" && v >= t.min && v <= t.max && (!t.integer || Number.isInteger(v));
        }
        return false;
    }
    // From shell.json over defaults.json; a bad value falls back with an INFO line.
    function configuredOf(key: string): var {
        const t = keys[key];
        const fallback = fallbackOf(key);
        let v = merged;
        for (const p of t.config)
            v = v && typeof v === "object" ? v[p] : undefined;
        if (v === undefined || JSON.stringify(v) === JSON.stringify(fallback))
            return fallback;
        if (validKey(key, v))
            return v;
        console.info(`settings: ${t.config.join(".")} = ${JSON.stringify(v)} is not valid, using the default`);
        return fallback;
    }
    // What a menu saved (SettingsState) wins over the config.
    function valueOf(key: string): var {
        const saved = SettingsState.get(key, undefined);
        return saved !== undefined && validKey(key, saved) ? saved : configuredOf(key);
    }
    // Save `v` for `key`; null goes back to the config. "" on success, else what is wrong.
    function setKey(key: string, v: var): string {
        if (!keys[key])
            return `unknown key: ${key}`;
        if (v === null || v === undefined) {
            SettingsState.remove(key);
            return "";
        }
        if (!validKey(key, v))
            return `not a value of ${key}: ${JSON.stringify(v)}`;
        SettingsState.set(key, v);
        return "";
    }
    // valueOf reads SettingsState.values and the config, so these follow every change.
    readonly property string menuPresentation: valueOf("shell.menuPresentation")
    readonly property bool soundUi: valueOf("sound.ui")
    readonly property int soundVolume: valueOf("sound.volume")
    readonly property string soundFolder: valueOf("sound.folder")
    readonly property bool soundBootLogin: valueOf("sound.bootLogin")
    readonly property var kbLayouts: valueOf("input.kbLayouts")
    readonly property string updateSign: valueOf("updates.sign")              // spec 015
    readonly property bool updateAutoCheck: valueOf("updates.autoCheck")
    // spec 017: idle time and the lock screen (ids of Settings.keys; Idle turns them into seconds)
    readonly property string powerScreenOff: valueOf("power.screenOff")
    readonly property string powerLockAfter: valueOf("power.lockAfter")
    readonly property string powerSuspendAfter: valueOf("power.suspendAfter")
    readonly property bool powerLockBeforeSuspend: valueOf("power.lockBeforeSuspend")
    readonly property bool powerNeverSleep: valueOf("power.neverSleep")
    readonly property string lockClock: valueOf("lock.clock")
    readonly property string lockInfo: valueOf("lock.info")
    // --- end spec 013 --------------------------------------------------------------------------------

    // --- spec 017 (FR-066): Suspend after's default, decided once ---------------------------------------
    // "15m" on a machine with an internal battery (UPower's laptop battery, or the "battery" fixture),
    // "never" without one (a mouse's battery doesn't count: Battery reads only the laptop battery). Kept in
    // SettingsState under firstRun.power.suspendAfter, the first time the shell starts with that key
    // missing. With fixtures the store lives in memory, so a test decides again on every start and the VM
    // keeps nothing. UPower answers a moment after the start: a battery decides at once, no battery after
    // the wait below.
    readonly property string firstRunSuspendKey: keys["power.suspendAfter"].firstRun
    property bool firstRunLoaded: false
    function decideFirstRun(final: bool): void {
        if (!firstRunLoaded || SettingsState.has(firstRunSuspendKey))
            return;
        if (Battery.bat.available)
            SettingsState.set(firstRunSuspendKey, "15m");
        else if (final)
            SettingsState.set(firstRunSuspendKey, "never");
        else
            return;
        console.info(`settings: Suspend after's default decided once: ${SettingsState.get(firstRunSuspendKey, "")}`);
    }
    Connections {
        target: Battery
        function onBatChanged(): void {
            root.decideFirstRun(false);
        }
    }
    Timer {
        id: firstRunWait
        interval: 5000
        onTriggered: root.decideFirstRun(true)
    }
    // SettingsState reads its file when it is made (synchronously); a fixture loaded later starts an empty
    // store in memory, which decides again. So: look a moment after the start, and whenever the key is gone.
    function lookFirstRun(): void {
        if (!firstRunLoaded || SettingsState.has(firstRunSuspendKey))
            return;
        decideFirstRun(false);
        if (!SettingsState.has(firstRunSuspendKey) && !firstRunWait.running)
            firstRunWait.restart();
    }
    Timer {
        interval: 300
        running: true
        onTriggered: {
            root.firstRunLoaded = true;
            root.lookFirstRun();
        }
    }
    Connections {
        target: SettingsState
        function onValuesChanged(): void {
            root.lookFirstRun();
        }
    }
    // --- end spec 017 ----------------------------------------------------------------------------------

    // --- spec 007: the terminal that runs terminal apps (APPS, research R4) -----------------------
    // An argv prefix: a terminal app opens as [...terminal, "-e", ...its command]. A non-empty list
    // of non-empty strings; anything else falls back to the default with a warning.
    readonly property var terminal: {
        const ok = v => Array.isArray(v) && v.length > 0 && v.every(x => typeof x === "string" && x !== "");
        if (ok(merged.terminal))
            return merged.terminal;
        if (merged.terminal !== undefined)
            console.warn("settings: terminal must be a non-empty list of strings, using the default");
        return ok(defaults.terminal) ? defaults.terminal : ["kitty"];
    }
    // --- end spec 007 ----------------------------------------------------------------------------
    // --- spec 008: the notifications' options (FR-039, FR-040) ---------------------------------------
    // The project's defaults (defaults.json) overridden key by key by the user's shell.json, each value
    // checked against its options. NotifyPrefs puts the saved choices (SettingsState) on top.
    readonly property var notificationChoices: ({
        position: ["corner", "top", "subtitle"],
        osdPosition: ["bottom", "top"],
        voice: ["relay", "yorhaos", "system"],
        log: ["session", "saved"],
        logSize: [100, 50, 200],
        onScreen: [3, 1, 5],
        duration: ["normal", "short", "long"],
        typing: [true, false],
        fullscreen: ["hold", "show"]
    })
    readonly property var notificationFallback: ({
        position: "corner", osdPosition: "bottom", voice: "relay", log: "session", logSize: 100,
        monitor: "", onScreen: 3, duration: "normal", typing: true, fullscreen: "hold"
    })
    // Is `v` a value notification option `key` can take? (monitor: any output name, "" = focused)
    function notificationValid(key: string, v: var): bool {
        if (key === "monitor")
            return typeof v === "string";
        return (notificationChoices[key] ?? []).includes(v);
    }
    readonly property var notificationsDefault: {
        const d = defaults.notifications && typeof defaults.notifications === "object" ? defaults.notifications : {};
        const out = {};
        for (const k of Object.keys(notificationFallback))
            out[k] = notificationValid(k, d[k]) ? d[k] : notificationFallback[k];
        return out;
    }
    // { values, user: [keys from shell.json] }. A bad value is ignored with an INFO line (FR-037).
    readonly property var notificationsConfigured: {
        const u = user.notifications && typeof user.notifications === "object" ? user.notifications : {};
        const out = Object.assign({}, notificationsDefault);
        const fromUser = [];
        for (const k of Object.keys(notificationFallback)) {
            if (u[k] === undefined)
                continue;
            if (notificationValid(k, u[k])) {
                out[k] = u[k];
                fromUser.push(k);
            } else {
                console.info(`settings: notifications.${k} = ${JSON.stringify(u[k])} is not an option, using the default`);
            }
        }
        return { values: out, user: fromUser };
    }
    readonly property var notifications: notificationsConfigured.values
    // --- end spec 008 --------------------------------------------------------------------------------

    FileView {
        id: defaultsFile
        path: Qt.resolvedUrl("../config/defaults.json").toString().replace("file://", "")
        blockLoading: true
    }

    FileView {
        id: userFile
        path: root.userPath
        printErrors: false          // a missing user file is the normal case
        watchChanges: true
        // A reload asked while a read is in flight is dropped by FileView, and nothing reads again:
        // read once the writing has stopped (truncate + write comes as two changes).
        onFileChanged: userFileQuiet.restart()
        onLoaded: root.readUser()
        onLoadFailed: error => root.userReadFailed(error)
    }
    // A FileView only watches a folder that exists when it reads. While shell.json is missing, this one
    // watches its folder, from the folder above: the folder showing up, or changing, reads the file again
    // (spec 019), and that read also makes userFile watch the new folder.
    FileView {
        path: root.userFileMissing ? Product.configDir : ""
        preload: false
        printErrors: false
        watchChanges: true
        onFileChanged: userFileQuiet.restart()
    }
    Timer {
        id: userFileQuiet
        interval: 100
        onTriggered: userFile.reload()
    }
}
