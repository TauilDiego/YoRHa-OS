pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "displays.js" as DisplaysJs

// The Hyprland backend of the compositor adapter (specs/007-menu-de-pausa/contracts/compositor.md
// §5): the ONLY file that imports Quickshell.Hyprland. Compositor.qml (the facade) loads it when
// the session is Hyprland's and owns everything that doesn't depend on the compositor (fixtures,
// validation, the bar's workspace rule, revisions). This file only reads the live state and acts.
//
// Monitors come from `hyprctl monitors -j`: Quickshell's Hyprland.monitors stays empty on Hyprland
// 0.56 with a Lua config, and its refresh*() calls empty the lists instead of refreshing them, so
// they are never called here.
Item {
    id: root

    readonly property string name: "hyprland"
    readonly property var capabilities: ({
        workspaceModel: "numbered",
        canFloat: true,
        canMoveToWorkspace: true,
        actsOnAnyWindow: true,
        hasGeometry: "rect",
        fullscreenKnown: true,
        keyboardLayouts: true,      // spec 013 (front C)
        // spec 019 (contracts/compositor-adapter.md)
        keyboardOptions: true,
        shortcutsList: true,
        configFile: true,
        // spec 017 (contracts/adaptador.md). lidSwitch: the lid part of the compositor side (018's
        // yorha-displays.lua) is there, i.e. it wrote this session's lid file (lidState below).
        sessionLock: true,
        screenPower: true,
        lidSwitch: root.lidPresent,
        // spec 018 (contracts/adaptador.md): this backend has a compositor side (yorha-displays.lua).
        // Whether it answers, in the right version, is `displays.available` (FR-027).
        monitorSet: true,
        nightLight: true            // spec 019, luz-noturna: hyprsunset (hyprland-ctm-control-v1)
    })

    // [Monitor] { name, x, y, w, h (logical), width, height (physical px), refreshRate (Hz), scale,
    // focused }; replaced only when a read says something new, because a change re-reads the windows.
    property var monitors: []
    // [Workspace] { key, index, label, monitor, focused, exists, windows: [id] }. The list and the
    // focus come from Quickshell's Hyprland.workspaces (live, what the bar has always read); the
    // monitor (empty there with a Lua config) and the windows come from the last reads of
    // `hyprctl workspaces -j` and `clients -j`.
    readonly property var workspaces: Hyprland.workspaces.values.map(ws => ({
        key: String(ws.id),
        index: ws.id,
        label: String(ws.name ?? ws.id),
        monitor: ws.monitor?.name || (workspaceMonitors[String(ws.id)] ?? ""),
        focused: ws.id === Hyprland.focusedWorkspace?.id,
        exists: true,
        windows: windows.filter(w => w.workspaceKey === String(ws.id)).map(w => w.id)
    }))
    // [Window] (contracts/compositor.md §2, plus the facade's flat fields), from `hyprctl clients
    // -j` (research R7): re-read at start and on the window and workspace events, a burst of
    // events folded into one read by a 50 ms timer. Replaced only when something changed; a read
    // that fails keeps the last list and says so in the log.
    property var windows: []
    // { workspace id: monitor name }, from `hyprctl workspaces -j`.
    property var workspaceMonitors: ({})
    // { monitor id: name }, from `hyprctl monitors -j` (a client names its monitor by id).
    property var monitorNames: ({})
    // Quickshell keeps the last active toplevel after its window closes or the focus moves to an
    // empty workspace, so the title would stay on the bar (audit D-08). Nothing in focus (the
    // activewindowv2 event with no address) or a focused workspace with no windows = no title.
    readonly property string activeTitle: nothingFocused || focusedWorkspaceEmpty ? "" : (Hyprland.activeToplevel?.title ?? startupTitle)
    property bool nothingFocused: false
    property bool windowsRead: false            // the first `clients -j` read came back
    readonly property bool focusedWorkspaceEmpty: {
        const ws = workspaces.find(w => w.focused);
        return windowsRead && ws !== undefined && ws.windows.length === 0;
    }
    // spec 008 (R11): is the window in focus full screen? From `hyprctl activewindow -j` (field
    // `fullscreen`, a mode: 0 none, 1 maximized, 2 full screen, 3 both; only the full-screen bit
    // counts), re-read on the fullscreen, active window and workspace events.
    property bool fullscreen: false

    signal changed()
    // U13 (audit D-04/D-05): a key bound to `global, yorha:<name>` (hyprland_global_shortcuts_v1)
    // reaches the shell over Wayland, without starting a process; the facade passes it on.
    signal shortcut(string name)

    GlobalShortcut {
        appid: "yorha"
        name: "pause"
        description: "Open or close the pause menu"
        onPressed: root.shortcut("pause")
    }
    GlobalShortcut {
        appid: "yorha"
        name: "settings"
        description: "Open or close the settings (SYSTEM)"
        onPressed: root.shortcut("settings")
    }

    // U13 (audit D-04): the keys typed while the menu opens. The menu key also puts Hyprland in the
    // submap "yorha-menu" (yorha-shell.lua), where these keys are bound to `global, yorha:key-<k>` and
    // every other key is swallowed, so nothing reaches the window under the menu before the menu has
    // the keyboard. The shell hands them to the menu and ends the submap once it has the keyboard
    // (endKeyCapture); the submap also ends by itself after 1.5 s.
    readonly property var menuKeys: {
        const out = [];
        for (const c of "abcdefghijklmnopqrstuvwxyz") {
            out.push(c);
            out.push("shift-" + c);
        }
        for (const c of "0123456789")
            out.push(c);
        return out.concat(["space", "minus", "period", "Return", "KP_Enter", "BackSpace", "Tab", "Escape", "Up", "Down"]);
    }
    signal menuKey(string name)
    Instantiator {
        model: root.menuKeys
        delegate: GlobalShortcut {
            required property string modelData
            appid: "yorha"
            name: "key-" + modelData
            description: "A key typed while the menu opens"
            onPressed: root.menuKey(modelData)
        }
    }
    property string submap: ""                  // the submap Hyprland is in (the "submap" event)
    function endKeyCapture(): void {
        if (submap !== "yorha-menu")
            return;
        submap = "";
        if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.submap("reset")`);
        else
            Hyprland.dispatch("submap reset");
    }

    // The index of the workspace shown on `monitorName` (0 = none known). Hyprland.monitors is
    // empty with a Lua config, so this is usually the focused workspace.
    function activeIndexOn(monitorName: string): int {
        const mon = Hyprland.monitors.values.find(m => m.name === monitorName);
        return (mon ? mon.activeWorkspace?.id : Hyprland.focusedWorkspace?.id) ?? 0;
    }

    function refresh(what: string): void {
        if (what === "monitors" || what === "all")
            readMonitors();
        if (what === "windows" || what === "all")
            windowsTimer.restart();
        if (what === "fullscreen" || what === "all")
            refreshFullscreen();
        if (what === "all")
            activeWindowQuery.running = true;
    }

    function focusWorkspace(key: string): void {
        const id = Number(key);
        const ws = Hyprland.workspaces.values.find(w => w.id === id);
        if (ws)
            ws.activate();
        else if (Hyprland.usingLua)     // a Lua config takes a Lua dispatcher expression
            Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
        else
            Hyprland.dispatch(`workspace ${id}`);
    }

    // The window actions (research R8, names confirmed by the T003 spike on Hyprland 0.56.2). The
    // facade has validated `id` and the workspace already; they are checked again here, because
    // they go into a dispatcher expression: an id that isn't ^0x[0-9a-f]+$ or a workspace that
    // isn't a whole 1–10 sends nothing and says so in the log. A Lua config takes hl.dsp.*
    // expressions; an old (hyprlang) config, the classic dispatchers.
    function focusWindow(id: string): void {
        if (!checked(id, "focus"))
            return;
        if (Hyprland.usingLua)          // goes to the window's workspace too (T003)
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${id}" })`);
        else
            Hyprland.dispatch(`focuswindow address:${id}`);
    }
    // To workspace `key` (a number 1–10) without following it: the monitor stays where it is.
    function moveWindow(id: string, key: string): void {
        if (!checked(id, "move"))
            return;
        const ws = Number(key);
        if (!/^[0-9]+$/.test(String(key)) || !Number.isInteger(ws) || ws < 1 || ws > 10) {
            console.warn(`compositor: hyprland move ${id} to workspace "${key}": not a whole 1–10, nothing sent`);
            return;
        }
        if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${ws}, follow = false, window = "address:${id}" })`);
        else
            Hyprland.dispatch(`movetoworkspacesilent ${ws},address:${id}`);
    }
    function toggleFloating(id: string): void {
        if (!checked(id, "float"))
            return;
        if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.window.float({ action = "toggle", window = "address:${id}" })`);
        else
            Hyprland.dispatch(`togglefloating address:${id}`);
    }
    // The polite close (the app may ask first), never a kill.
    function closeWindow(id: string): void {
        if (!checked(id, "close"))
            return;
        if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${id}" })`);
        else
            Hyprland.dispatch(`closewindow address:${id}`);
    }

    function checked(id: string, op: string): bool {
        if (validId(id))
            return true;
        console.warn(`compositor: hyprland ${op} on window "${id}": not an address (^0x[0-9a-f]+$), nothing sent`);
        return false;
    }

    function validId(id: string): bool {
        return /^0x[0-9a-f]+$/.test(id);
    }

    function readMonitors(): void {
        monitorQuery.running = true;
    }
    Process {
        id: monitorQuery
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text);
                    const names = {};
                    for (const m of list)
                        names[String(m.id)] = String(m.name);
                    const next = list.map(m => ({
                        name: String(m.name),
                        x: Number(m.x) || 0,
                        y: Number(m.y) || 0,
                        w: Math.round(m.width / (m.scale || 1)),
                        h: Math.round(m.height / (m.scale || 1)),
                        width: Number(m.width) || 0,
                        height: Number(m.height) || 0,
                        refreshRate: Number(m.refreshRate) || 0,
                        scale: m.scale,
                        focused: m.focused === true
                    }));
                    if (JSON.stringify(next) !== JSON.stringify(root.monitors)) {
                        root.monitorNames = names;
                        root.monitors = next;
                    }
                    // spec 017: each screen's power, kept apart so a change doesn't re-read the windows
                    const power = {};
                    for (const m of list)
                        power[String(m.name)] = m.dpmsStatus !== false;
                    if (JSON.stringify(power) !== JSON.stringify(root.screenPowerStates))
                        root.screenPowerStates = power;
                } catch (e) {
                    // keep the last known monitors
                }
            }
        }
    }

    // Hyprland.activeToplevel stays empty until the first focus event after a (re)start, so
    // the title at startup comes from `hyprctl activewindow -j`.
    property string startupTitle: ""

    Process {
        id: activeWindowQuery
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.startupTitle = JSON.parse(text).title ?? "";
                } catch (e) {
                    root.startupTitle = "";
                }
                root.nothingFocused = root.startupTitle === "" && Hyprland.activeToplevel === null;
            }
        }
    }

    // --- spec 008: the full-screen window in focus (R11) -------------------------------------------
    Process {
        id: fullscreenQuery
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const fs = JSON.parse(text).fullscreen;
                    root.fullscreen = fs === true || (Number(fs) & 2) !== 0;
                } catch (e) {
                    root.fullscreen = false;      // no window in focus
                }
            }
        }
    }
    function refreshFullscreen(): void {
        if (fullscreenQuery.running)
            fullscreenAgain.restart();
        else
            fullscreenQuery.running = true;
    }
    Timer {
        id: fullscreenAgain
        interval: 50
        onTriggered: root.refreshFullscreen()
    }
    // --- end spec 008 --------------------------------------------------------------------------------

    // --- spec 013, front C: the keyboard layouts (research R6; spec 019, FR-040) -----------------------
    // A write like any other keyboard value's (setConfigValues). What the compositor has now comes from
    // the config's reads. After a reload, whether they come back is FileWins' decision, never this file's.
    // Only XKB layout names go into the command (a-z, 2–8 letters), whoever calls.
    function setKeyboardLayouts(list: var): string {
        if (!Array.isArray(list) || list.length === 0 || !list.every(x => /^[a-z]{2,8}$/.test(String(x))))
            return "error: not a list of layout names";
        return setConfigValues({ kbLayout: list.join(",") });
    }

    // fix-kblayout: the active layout survives a new list. Hyprland goes back to the first layout every
    // time kb_layout is set (a write here, or a reload). What each keyboard had comes from
    // `hyprctl -j devices`, read again after every activelayout event, except while a write of kb_layout
    // or a reload is on its way (layoutHold): the events then are the reset itself. After the write,
    // every keyboard on the new list goes back to its layout when the list still has it, else stays on
    // the first one.
    property var layoutMemory: ({})              // keyboard name → layout name ("br")
    property bool layoutHold: false
    property string layoutWriting: ""            // the list in the write on its way
    property string layoutTarget: ""             // the list just written, waiting for the read after it
    property int devicesSerial: 0                // runs of devicesQuery started
    property int devicesRun: 0                   // the serial of the run going on
    property int layoutReadFrom: 0               // only a run from this serial on sees the write
    property int layoutPreReadFrom: 0            // a write of kb_layout waits for a run from this serial on
    property bool layoutFresh: false             // that run came: the memory is the moment's
    function keyboardsOf(text: string): var {
        try {
            const kbs = JSON.parse(text).keyboards;
            if (!Array.isArray(kbs))
                return null;
            return kbs.map(k => ({
                name: String(k.name ?? ""),
                layout: String(k.layout ?? ""),
                index: Number.isInteger(k.active_layout_index) ? k.active_layout_index : 0,
                activeIndex: Number.isInteger(k.active_layout_index) ? k.active_layout_index : -1,
                main: k.main === true
            }));
        } catch (e) {
            return null;
        }
    }
    function readDevices(): void {
        if (devicesQuery.running) {
            devicesAgain.restart();
            return;
        }
        devicesRun = ++devicesSerial;
        devicesQuery.running = true;
    }
    Timer {
        id: devicesAgain
        interval: 50
        onTriggered: root.readDevices()
    }
    Process {
        id: devicesQuery
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: root.devicesRead(root.keyboardsOf(text), root.devicesRun)
        }
    }
    function devicesRead(kbs: var, run: int): void {
        // spec 021 (front A): the main keyboard's index, for the bar's layout icon (-1 = not known)
        if (kbs === null) {
            keyboardLayoutIndex = -1;
        } else {
            const mainKb = kbs.find(k => k.main) ?? kbs[0];
            keyboardLayoutIndex = mainKb && mainKb.activeIndex >= 0 ? mainKb.activeIndex : -1;
        }
        if (layoutTarget !== "" && run >= layoutReadFrom) {
            const list = layoutTarget.split(",");
            layoutTarget = "";
            const cmds = [];
            for (const k of (kbs ?? [])) {
                if (k.layout !== list.join(",") || !/^[A-Za-z0-9_.:-]+$/.test(k.name))
                    continue;
                const want = Math.max(0, list.indexOf(layoutMemory[k.name] ?? ""));
                if (k.index !== want)
                    cmds.push(`switchxkblayout ${k.name} ${want}`);
            }
            if (cmds.length > 0) {
                layoutSwitch.command = ["hyprctl", "--batch", cmds.join(" ; ")];
                layoutSwitch.running = true;
                return;
            }
            layoutHold = false;
        }
        const pre = layoutPreReadFrom > 0 && run >= layoutPreReadFrom;
        if (!layoutHold && kbs !== null) {
            const m = {};
            for (const k of kbs)
                m[k.name] = (k.layout.split(",")[k.index] ?? "").trim();
            layoutMemory = m;
        }
        if (pre) {
            layoutPreReadFrom = 0;
            layoutFresh = writeAsked.kbLayout !== undefined;
            flushWrite();
        }
    }
    Process {
        id: layoutSwitch
        stdout: StdioCollector {
            id: layoutSwitchOut
        }
        onExited: code => {
            if (code !== 0 || !layoutSwitchOut.text.startsWith("ok"))
                console.info(`compositor: the layout back after the new list failed (${code}): ${layoutSwitchOut.text.trim()}`);
            root.layoutHold = false;
            root.readDevices();
        }
    }
    // A reload's read that wrote no list lets the memory follow again; the timer only covers a read
    // that never ends.
    function layoutReloadDone(): void {
        if (!layoutHold || layoutWriting !== "" || layoutTarget !== "" || layoutSwitch.running
                || writeAsked.kbLayout !== undefined)
            return;
        layoutHold = false;
        readDevices();
    }
    Timer {
        id: layoutReloadGuard
        interval: 3000
        onTriggered: root.layoutReloadDone()
    }
    // --- end front C ---------------------------------------------------------------------------------

    // --- spec 021 (front A, FR-009): which of the layouts is in use, for the bar's layout icon ---------
    // The main keyboard's `active_layout_index` from `hyprctl devices -j`, read at the start and again on
    // the `activelayout` event (a switch) and after a reload: no polling. -1 = not known.
    // Read by fix-kblayout's devicesQuery (one reader of `hyprctl -j devices`), set in devicesRead().
    property int keyboardLayoutIndex: -1
    function readKeyboardLayoutIndex(): void {
        readDevices();
    }
    // --- end spec 021 front A --------------------------------------------------------------------------

    // --- spec 019: the config file's values (contracts/compositor-adapter.md, research R1) ------------
    // The session's id: the same while the compositor lives, new on a new login (proved, T003 P7).
    readonly property string sessionId: String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "")
    // The last read: { repeatDelay, repeatRate, kbOptions, kbLayout }, null before the first one.
    property var configValues: null
    // The keys of system/hypr/yorha-shell.lua, only to show (FR-030, research R2): the shell doesn't
    // interpret the Lua, and lab/check-019 compares this list with that file's binds.
    readonly property var shortcuts: [
        { id: "pause", keys: "Esc", usesMod: true },
        { id: "settings", keys: "I", usesMod: true },
        { id: "wallpaper", keys: "T", usesMod: true },
        { id: "log", keys: "N", usesMod: true },
        { id: "dnd", keys: "CTRL+N", usesMod: true },
        { id: "volumeUp", keys: "XF86AudioRaiseVolume", usesMod: false },
        { id: "volumeDown", keys: "XF86AudioLowerVolume", usesMod: false },
        { id: "mute", keys: "XF86AudioMute", usesMod: false },
        { id: "micMute", keys: "XF86AudioMicMute", usesMod: false },
        { id: "brightnessUp", keys: "XF86MonBrightnessUp", usesMod: false },
        { id: "brightnessDown", keys: "XF86MonBrightnessDown", usesMod: false }
    ]
    // The modifier in use, read again after each reload, as the file runs again: nil is the default of
    // yorha-shell.lua, SUPER. "" if the answer is no such thing.
    property string shortcutModifier: ""
    function modifierOf(reply: string): string {
        const s = reply.trim();
        if (s === "nil")
            return "SUPER";
        return /^[A-Z0-9_ +]+$/.test(s) ? s.replace(/ *\+ */g, "+") : "";
    }
    Process {
        id: modifierQuery
        command: ["hyprctl", "repl", "return YORHA_MOD"]
        stdout: StdioCollector {
            onStreamFinished: root.shortcutModifier = root.modifierOf(text)
        }
    }
    // `repl`, `eval` and `dispatch` empty Hyprland's `configerrors` (the overlay stays; lab, 03.11), and
    // the read that compares needs them (FR-042). So this runs only after a read of a config without
    // errors, with no other read on its way: a config with errors keeps the person's `configerrors`.
    property bool modifierDue: false
    function readModifier(): void {
        if (modifierDue && !configQuery.running && !(readRank[readNext] > 0)) {
            modifierDue = false;
            modifierQuery.running = true;
        }
    }
    signal configRead(var values, string trigger, var errors)
    signal configWriteDone(bool ok, string error)

    // One batch request is one read, with no reload in the middle. Asked during a read, a read runs
    // after it, keeping the strongest trigger: a reload's comparison is never lost to a poll.
    readonly property var readRank: ({ poll: 0, start: 1, reload: 2 })
    property string readTrigger: ""
    property string readNext: ""
    function readConfig(trigger: string): void {
        // A write on its way when a reload arrives may land after it: then the value read is the
        // write's, and not the file's, and the config's errors are gone (see modifierQuery). That read
        // can't compare (see where it ends).
        if (trigger === "reload" && (configSet.running || modifierQuery.running))
            writeCrossedReload = true;
        if (configQuery.running) {
            if (readNext === "" || readRank[trigger] > readRank[readNext])
                readNext = trigger;
            return;
        }
        readTrigger = trigger;
        readSerial = writeSerial;
        configQuery.running = true;
    }
    property bool writeCrossedReload: false
    // "[[EMPTY]]" is how getoption says an empty string (T003 P9).
    function optionText(reply: var): string {
        const s = String(reply?.str ?? "");
        return s === "[[EMPTY]]" ? "" : s;
    }
    // The replies come one after the other: each one is a JSON value, and they are split where one
    // ends. null if any of the five didn't come back whole: a read half done is no read at all.
    function parseConfigReplies(text: string): var {
        const parts = [];
        let rest = text.trim();
        while (rest !== "" && parts.length < 5) {
            const cut = rest.indexOf("\n\n");
            parts.push(cut < 0 ? rest : rest.slice(0, cut));
            rest = cut < 0 ? "" : rest.slice(cut + 2).trim();
        }
        if (parts.length !== 5)
            return null;
        try {
            const r = parts.map(p => JSON.parse(p));
            if (!Number.isInteger(r[0].int) || !Number.isInteger(r[1].int) || typeof r[2].str !== "string"
                    || typeof r[3].str !== "string" || !Array.isArray(r[4]))
                return null;
            return {
                values: { repeatDelay: r[0].int, repeatRate: r[1].int, kbOptions: optionText(r[2]), kbLayout: optionText(r[3]) },
                errors: r[4].map(x => String(x)).filter(x => x.trim() !== "")
            };
        } catch (e) {
            return null;
        }
    }
    Process {
        id: configQuery
        command: ["hyprctl", "--batch", "j/getoption input:repeat_delay ; j/getoption input:repeat_rate ; j/getoption input:kb_options ; j/getoption input:kb_layout ; j/configerrors"]
        stdout: StdioCollector {
            onStreamFinished: {
                const asked = root.readTrigger;
                const read = root.parseConfigReplies(text);
                if (!read) {
                    console.info(`compositor: the config read (${asked}) didn't come back whole, nothing compared`);
                    return;
                }
                // A poll that started before a write says nothing about it: that write's own read comes.
                if (asked === "poll" && root.readSerial !== root.writeSerial)
                    return;
                if (JSON.stringify(read.values) !== JSON.stringify(root.configValues))
                    root.configValues = read.values;
                if (asked === "poll") {
                    root.configRead(read.values, asked, read.errors);
                    return;
                }
                // What is still waiting to be written came from what is saved, and comes back from it
                // now if it is still saved: FileWins reapplies over this read.
                root.writeAsked = {};
                // "start" compares nothing and reapplies what is saved: the base stays, and the next
                // reload looks again (FR-039).
                const trigger = asked === "reload" && root.writeCrossedReload ? "start" : asked;
                root.writeCrossedReload = false;
                root.configRead(read.values, trigger, read.errors);
                root.modifierDue = read.errors.length === 0;
            }
        }
        onExited: {
            const asked = root.readTrigger;
            root.flushWrite();
            if (asked === "reload")
                root.layoutReloadDone();              // fix-kblayout
            root.readModifier();
            if (root.readNext === "")
                return;
            const next = root.readNext;
            root.readNext = "";
            root.readConfig(next);
        }
    }

    // Only the keys of `map`, in one eval. Numbers are checked; texts only with ^[a-z0-9_:,]*$, because
    // they go into the command (as setKeyboardLayouts). The last wanted one wins (research R3).
    readonly property var configKeys: ({ repeatDelay: "repeat_delay", repeatRate: "repeat_rate", kbOptions: "kb_options", kbLayout: "kb_layout" })
    property string writeCode: ""
    property var writeAsked: ({})                // key → value, not sent yet
    property int writeSerial: 0
    property int readSerial: 0
    function configLine(k: string, v: var): string {
        return k === "repeatDelay" || k === "repeatRate" ? `${configKeys[k]} = ${v}` : `${configKeys[k]} = "${v}"`;
    }
    function problemIn(map: var): string {
        for (const k of Object.keys(map)) {
            const v = map[k];
            if (!configKeys[k])
                return `unknown value ${k}`;
            if (k === "repeatDelay" || k === "repeatRate") {
                if (!Number.isInteger(v) || v < 0 || v > 100000)
                    return `${k} is not a whole number`;
            } else if (typeof v !== "string" || !/^[a-z0-9_:,]*$/.test(v)) {
                return `${k} has characters that can't go in the command`;
            }
        }
        return "";
    }
    // From here on configValues already has what was asked: a write ends with a read, and a refused one
    // goes back to the real value there. So the next change compares with what is on its way.
    function setConfigValues(map: var): string {
        const given = map ?? {};
        const problem = problemIn(given);
        if (problem !== "") {
            configWriteDone(false, problem);
            return `error: ${problem}`;
        }
        if (Object.keys(given).length === 0)
            return "ok";
        writeSerial++;
        writeAsked = Object.assign({}, writeAsked, given);
        if (configValues)
            configValues = Object.assign({}, configValues, given);
        flushWrite();
        return "ok";
    }
    // Never during a read that compares, or with one waiting: what it finds has to be the file's value.
    function flushWrite(): void {
        const keys = Object.keys(writeAsked);
        if (keys.length === 0 || configSet.running || (configQuery.running && readTrigger !== "poll")
                || readRank[readNext] > 0)
            return;
        // fix-kblayout: a new list waits for a fresh read of the active layouts (Hyprland doesn't always
        // say activelayout after a switch), except after a reload, which already reset them: then the
        // memory from before it counts.
        if (writeAsked.kbLayout !== undefined && !layoutHold && !layoutFresh) {
            if (layoutPreReadFrom === 0) {
                layoutPreReadFrom = devicesSerial + 1;
                readDevices();
            }
            return;
        }
        writeCode = `hl.config({ input = { ${keys.map(k => configLine(k, writeAsked[k])).join(", ")} } })`;
        if (writeAsked.kbLayout !== undefined) {             // the reset's events aren't the person's
            layoutHold = true;
            layoutWriting = writeAsked.kbLayout;
        }
        layoutFresh = false;
        writeAsked = {};
        configSet.command = ["hyprctl", "eval", writeCode];
        configSet.running = true;
    }
    Process {
        id: configSet
        stdout: StdioCollector {
            id: configSetOut
        }
        onExited: code => {
            const good = code === 0 && configSetOut.text.startsWith("ok");
            if (!good)
                console.info(`compositor: "${root.writeCode}" failed (${code}): ${configSetOut.text.trim()}`);
            root.configWriteDone(good, good ? "" : configSetOut.text.trim());
            // fix-kblayout: a new list written: each keyboard back to its layout, after a fresh read
            if (root.layoutWriting !== "") {
                if (good) {
                    root.layoutTarget = root.layoutWriting;
                    root.layoutReadFrom = root.devicesSerial + 1;
                } else {
                    root.layoutHold = false;
                }
                root.layoutWriting = "";
                root.readDevices();
            }
            root.readConfig("poll");
            root.flushWrite();
        }
    }
    // --- end spec 019 ---------------------------------------------------------------------------------

    // --- spec 017: the lock screen and the screen power (contracts/adaptador.md) ---------------------
    // misc:allow_session_lock_restore, the value in effect (the person's file may turn it off, D2): with
    // it off, a shell that locks again after a crash dies in a loop (research B2), so Lock asks this
    // before it locks again. Read at start and after every reload; unknown counts as false. getoption
    // doesn't touch configerrors (only repl, eval and dispatch do). 0.57 answers "bool", 0.56 "int".
    property bool lockRestore: false
    property bool lockRestoreKnown: false
    signal lockRestoreRead()
    Process {
        id: lockRestoreQuery
        command: ["hyprctl", "-j", "getoption", "misc:allow_session_lock_restore"]
        stdout: StdioCollector {
            onStreamFinished: {
                let on = false;
                try {
                    const r = JSON.parse(text);
                    on = r.bool === true || r.int === 1;
                } catch (e) {
                    console.info(`compositor: allow_session_lock_restore unreadable (${text.trim()}), taken as false`);
                }
                root.lockRestore = on;
                root.lockRestoreKnown = true;
                root.lockRestoreRead();
            }
        }
    }
    function readLockRestore(): void {
        if (lockRestoreQuery.running)
            lockRestoreAgain.restart();
        else
            lockRestoreQuery.running = true;
    }
    Timer {
        id: lockRestoreAgain
        interval: 50
        onTriggered: root.readLockRestore()
    }
    // { <screen>: bool }, from dpmsStatus in `hyprctl monitors -j` (re-read after every change asked here).
    property var screenPowerStates: ({})
    // Turn screens off or on (an empty list = every screen). Any key or motion turns them on through
    // Hyprland itself, with the options yorha-shell.lua sets (research B7).
    function setScreenPower(on: bool, screens: var): string {
        const list = Array.isArray(screens) ? screens.map(x => String(x)) : [];
        if (!list.every(n => /^[A-Za-z0-9_.-]+$/.test(n)))
            return "error: not a screen name";
        const action = on ? "on" : "off";
        const one = n => Hyprland.usingLua
            ? (n === "" ? `hl.dsp.dpms({ action = "${action}" })` : `hl.dsp.dpms({ action = "${action}", monitor = "${n}" })`)
            : `dpms ${action}${n === "" ? "" : " " + n}`;
        for (const n of (list.length === 0 ? [""] : list))
            Hyprland.dispatch(one(n));
        scaleQuery.restart();
        return "ok";
    }
    // spec 017, amendment of 12.11 (FR-082): dpmsStatus read again now (Lid's guard over a closed lid).
    function refreshScreenPower(): void {
        scaleQuery.restart();
    }
    // The lid as the compositor's side keeps it (front C; YORHA_DISPLAYS.status().lid, spec 017
    // contracts/lado-do-compositor.md): { closed, offByLid, personBind, device, hasLid, inner, otherOn,
    // registered, last }, or null when that side isn't there (no include, another version, another
    // session's file). It is read from the file the Lua rewrites on every change
    // ($XDG_RUNTIME_DIR/yorha-shell/lid.json), not by `hyprctl repl`, which would empty configerrors (019).
    property var lidState: null
    readonly property bool lidPresent: lidState !== null       // apart, so capabilities don't follow every write
    readonly property string lidPath: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/yorha-shell/lid.json`
    readonly property string session: String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "")
    FileView {
        id: lidFile
        path: root.lidPath
        printErrors: false
        watchChanges: true
        // truncate + write comes as two changes: read once the writing stopped
        onFileChanged: lidQuiet.restart()
        onLoaded: root.readLid(text())
        onLoadFailed: root.readLid("")
    }
    Timer {
        id: lidQuiet
        interval: 50
        onTriggered: lidFile.reload()
    }
    // The watch is lost when the file is made again (a new session's first write): read it now and then.
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: lidFile.reload()
    }
    property string lidText: ""
    function readLid(text: string): void {
        const t = String(text ?? "").trim();
        if (t === lidText)
            return;
        lidText = t;
        let st = null;
        try {
            const j = t === "" ? null : JSON.parse(t);
            if (j && j.session === root.session && j.version === root.displaysApi)
                st = {
                    closed: j.closed === true, offByLid: String(j.offByLid ?? ""), personBind: j.personBind === true,
                    device: String(j.device ?? ""), hasLid: j.hasLid === true, inner: String(j.inner ?? ""),
                    otherOn: j.otherOn === true, registered: Array.isArray(j.registered) ? j.registered : [],
                    last: j.last ?? null, seq: Number(j.seq ?? 0)
                };
        } catch (e) {
            console.info(`compositor: the lid file is unreadable (${e}); kept as it was`);
            return;
        }
        lidState = st;
    }
    // --- end spec 017 ----------------------------------------------------------------------------------

    // --- spec 018: the DISPLAYS tab (contracts/adaptador.md, contracts/lado-do-compositor.md) ----------
    // The compositor side lives in Hyprland (system/hypr/yorha-displays.lua, YORHA_DISPLAYS). This file
    // reads its status() (JSON) by `hyprctl repl`, with `hyprctl monitors all -j` read alongside for the
    // live fields, and passes the tab's requests on. `repl` empties `configerrors` (019), so it never runs
    // during a config read that compares, nor in the 1.5 s after a configreloaded, when the 019 read and
    // the compositor side's helper read them.
    readonly property string displaysApi: "1"            // YORHA_DISPLAYS.version this shell speaks
    property var displays: DisplaysJs.empty("")
    property bool displaysWatching: false                // the tab is on screen (the facade sets it)
    signal displaysRead(var status)
    signal displaysDone(string op, bool ok, string text)
    property double displaysQuietUntil: 0
    property bool displaysAgain: false
    property var displaysAll: []
    function displaysBlocked(): bool {
        return configQuery.running || readRank[readNext] > 0 || Date.now() < displaysQuietUntil;
    }
    function refreshDisplays(): void {
        if (displaysAllQuery.running || displaysStatusQuery.running) {
            displaysAgain = true;
            return;
        }
        if (displaysBlocked()) {
            displaysWait.restart();
            return;
        }
        displaysAllQuery.running = true;
    }
    Timer {
        id: displaysWait
        interval: 250
        onTriggered: root.refreshDisplays()
    }
    Process {
        id: displaysAllQuery
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const l = JSON.parse(text);
                    root.displaysAll = Array.isArray(l) ? l : [];
                } catch (e) {
                    root.displaysAll = [];
                }
            }
        }
        onExited: {
            if (root.displaysFromFile) {
                root.displaysFromFile = false;
                // the tab opened meanwhile: its own read (repl) is the fresh one, the file may be older
                if (!root.displaysWatching) {
                    root.applyDisplaysStatus(root.displaysFileText);
                    return;
                }
            }
            if (root.displaysBlocked())
                displaysWait.restart();
            else
                displaysStatusQuery.running = true;
        }
    }
    Process {
        id: displaysStatusQuery
        command: ["hyprctl", "repl", 'return YORHA_DISPLAYS and YORHA_DISPLAYS.status and YORHA_DISPLAYS.status() or "null"']
        stdout: StdioCollector {
            onStreamFinished: root.applyDisplaysStatus(text)
        }
        onExited: {
            if (root.displaysAgain) {
                root.displaysAgain = false;
                root.refreshDisplays();
            }
        }
    }
    function applyDisplaysStatus(text: string): void {
        const t = String(text ?? "").trim();
        let lua = null, reason = "";
        if (t === "null" || t === "nil" || t === "") {
            reason = "missing";
        } else {
            try {
                lua = JSON.parse(t);
                if (!lua || typeof lua !== "object")
                    throw new Error("not an object");
                if (String(lua.version) !== root.displaysApi)
                    reason = "version";
            } catch (e) {
                lua = null;
                reason = "unreadable";
            }
        }
        const next = DisplaysJs.merge(lua, root.displaysAll, { available: reason === "", reason: reason });
        root.displays = next;
        root.displaysRead(next);
    }
    // The requests, one at a time: { op, code }.
    property var displaysQueue: []
    property string displaysOp: ""
    function displaysCall(op: string, code: string): void {
        displaysQueue = displaysQueue.concat([{ op: op, code: code }]);
        displaysFlush();
    }
    function displaysFlush(): void {
        if (displaysAction.running || displaysQueue.length === 0)
            return;
        if (displaysBlocked()) {
            displaysFlushLater.restart();
            return;
        }
        const next = displaysQueue[0];
        displaysQueue = displaysQueue.slice(1);
        displaysOp = next.op;
        displaysAction.command = ["hyprctl", "repl", next.code];
        displaysAction.running = true;
    }
    Timer {
        id: displaysFlushLater
        interval: 100
        onTriggered: root.displaysFlush()
    }
    Process {
        id: displaysAction
        stdout: StdioCollector {
            id: displaysActionOut
        }
        onExited: code => {
            let t = displaysActionOut.text.trim();
            if (code !== 0 || t === "" || t === "nil")
                t = t === "" || t === "nil" ? "error: the compositor side didn't answer" : `error: ${t}`;
            root.displaysDone(root.displaysOp, t === "ok" || t.startsWith("ok "), t);
            root.refreshDisplays();
            root.displaysFlush();
        }
    }
    // A guard in the Lua too: a request to an absent or other-version side answers instead of failing.
    function displaysGuarded(call: string): string {
        return `if not (YORHA_DISPLAYS and YORHA_DISPLAYS.version == "${displaysApi}") then return "error: the compositor side is missing or of another version" end return YORHA_DISPLAYS.${call}`;
    }
    function displaysTry(arrangement: var, ms: int): void {
        const lit = DisplaysJs.luaArrangement(arrangement);
        const t = Number.isInteger(ms) && ms >= 1000 && ms <= 60000 ? ms : 15000;
        if (lit === "") {
            displaysDone("try", false, "error: a screen name or value can't go in the command");
            return;
        }
        displaysCall("try", displaysGuarded(`try(${lit}, ${t})`));
    }
    function displaysKeep(): void {
        displaysCall("keep", displaysGuarded("keep()"));
    }
    function displaysRevert(): void {
        displaysCall("revert", displaysGuarded('revert("revert")'));
    }
    function displaysForgetSet(): void {
        displaysCall("forget", displaysGuarded("forget_set(15000)"));
    }
    // The focus to a screen (Identify, the dialog), as check-019 already does it.
    function focusMonitor(name: string): void {
        if (!DisplaysJs.validName(name)) {
            console.warn(`compositor: hyprland focus monitor "${name}": not a screen name, nothing sent`);
            return;
        }
        if (Hyprland.usingLua)
            Hyprland.dispatch(`hl.dsp.focus({ monitor = "${name}" })`);
        else
            Hyprland.dispatch(`focusmonitor ${name}`);
    }
    // A screen came or went: after the compositor side's restore (1 s wait + helper), read again.
    Timer {
        id: displaysAfterEvent
        interval: 1200
        onTriggered: root.refreshDisplays()
    }
    // Fix of 15.11: with the tab closed, the compositor side's status comes from the file it rewrites after every
    // restore, Keep, Revert and screen move ($XDG_RUNTIME_DIR/yorha-shell/displays-status.json), never by `repl`,
    // which would empty configerrors (019; Hyprland's own error banner reads them too). So the tab's drift
    // (FR-030) is known, and logged, when the kept arrangement didn't hold, with no read of the shell's own.
    readonly property string displaysStatusPath: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/yorha-shell/displays-status.json`
    property string displaysFileText: ""
    property bool displaysFromFile: false
    FileView {
        id: displaysStatusFile
        path: root.displaysStatusPath
        printErrors: false
        watchChanges: true
        onFileChanged: displaysFileQuiet.restart()
        onLoaded: root.readDisplaysFile(text())
    }
    Timer {
        id: displaysFileQuiet
        interval: 50
        onTriggered: displaysStatusFile.reload()
    }
    // The watch is lost when the file is made again (a new session's first write): read it now and then.
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: displaysStatusFile.reload()
    }
    function readDisplaysFile(text: string): void {
        const t = String(text ?? "").trim();
        if (t === displaysFileText)
            return;
        displaysFileText = t;
        if (t === "" || displaysWatching || displaysAllQuery.running || displaysStatusQuery.running)
            return;                            // (with the tab on screen, its own reads every 600 ms)
        try {
            const l = JSON.parse(t);
            if (!l || String(l.session ?? "") !== root.session)
                return;
        } catch (e) {
            return;
        }
        displaysFromFile = true;
        displaysAllQuery.running = true;       // the live fields alongside (monitors all: no configerrors effect)
    }
    // --- end spec 018 ---------------------------------------------------------------------------------

    Component.onCompleted: {
        readLockRestore();          // spec 017: before anything can ask for a lock
        refresh("all");
        readConfig("start");
        readDevices();              // fix-kblayout: the active layouts before any write; spec 021: the bar's index
        displaysStart.start();
    }
    // spec 018: one read soon after the start, so `displays.available` (Apply's reason) is known.
    Timer {
        id: displaysStart
        interval: 2500
        onTriggered: root.refreshDisplays()
    }

    // --- spec 019, luz-noturna: the night light (contracts/compositor-adapter.md, FR-062 to FR-065) ---
    // The product's own hyprsunset, a child of the shell: started with `-t <K>` when the screen should be
    // warm, retuned over its IPC (`hyprctl hyprsunset temperature <K>`), stopped for normal (Hyprland puts
    // the identity matrix back when the client goes). HOME and XDG_CONFIG_HOME point to an empty folder,
    // so the person's hyprsunset.conf is never read (probe S2; 0.4.0 has no -c). Its PID goes to a file,
    // and it gets SIGTERM when the shell goes (pdeathsig, below); an orphan that still outlived a shell is
    // recognised by the next one and stopped (nightLightCleanup, which the facade calls outside fixtures;
    // nothing starts before it is done). A non-zero exit, or an IPC
    // that doesn't answer "ok" while ours is alive (a second hyprsunset steals its socket, probe S3), is
    // a failure: up to 3 more tries, 2 s, 5 s and 10 s apart (a lost socket restarts at once); then
    // `error` stays until a different request. `hyprctl hyprsunset identity` is never sent: without an
    // argument it turns the identity matrix ON (probe S1). The last request wins.
    readonly property string nightDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/yorha-shell"
    readonly property string nightPidFile: nightDir + "/hyprsunset.pid"
    readonly property string nightHome: nightDir + "/hyprsunset-home"
    readonly property var nightDelays: [2000, 5000, 10000]
    property int nightWanted: 0                 // the last request, in kelvin (0 = normal)
    property int nightKelvin: 0                 // what the running one was started with, or last told
    property int nightTries: 0                  // tries after a failure, for this request
    property string nightError: ""              // set only once the tries are spent
    property string nightSaid: ""               // hyprsunset's last "✖ …" line
    property bool nightReady: false             // the orphan check is done
    property bool nightStopping: false          // a stop we asked for is under way
    property bool nightIpcAgain: false          // a request came while the IPC call ran
    property int nightPid: 0
    readonly property var nightLightState: ({
        running: nightProc.running, pid: nightProc.running ? nightPid : 0, kelvin: nightProc.running ? nightKelvin : 0,
        error: nightError, tries: nightTries, ready: nightReady
    })

    function nightLightSet(kelvin: int): void {
        const k = Math.max(0, Math.round(Number(kelvin) || 0));
        if (k !== nightWanted) {
            nightWanted = k;
            nightTries = 0;
            nightError = "";
            nightRetry.stop();
        }
        nightApply();
    }
    function nightLightRefresh(): void {
        if (nightProc.running && !nightStopping && nightWanted > 0)
            nightTell(nightWanted);
    }
    function nightLightCleanup(): void {
        if (!nightReady && !nightOrphan.running)
            nightOrphan.running = true;
    }
    function nightApply(): void {
        if (!nightReady)
            return;                              // nightOrphan's end applies
        if (nightWanted === 0) {
            nightRetry.stop();
            if (nightProc.running && !nightStopping) {
                nightStopping = true;
                nightProc.running = false;
            }
            return;
        }
        if (nightProc.running && !nightStopping) {
            if (nightKelvin !== nightWanted)
                nightTell(nightWanted);
        } else if (!nightProc.running && !nightRetry.running) {
            nightStart();
        }                                        // stopping: its exit starts the new one
    }
    function nightStart(): void {
        nightSaid = "";
        nightKelvin = nightWanted;
        // setpriv (util-linux) --pdeathsig: Quickshell doesn't stop its children when it is terminated, so
        // the kernel does (SIGTERM to hyprsunset when the shell goes, even with SIGKILL); sh, setpriv and
        // hyprsunset are one PID (exec), the one in the file.
        nightProc.command = ["sh", "-c", 'mkdir -p "$1" && echo $$ > "$2" && exec setpriv --pdeathsig TERM hyprsunset -t "$3"',
            "sh", nightHome, nightPidFile, String(nightWanted)];
        nightProc.running = true;
    }
    function nightTell(kelvin: int): void {
        if (nightIpc.running) {
            nightIpcAgain = true;
            return;
        }
        nightIpc.kelvin = kelvin;
        nightIpc.command = ["hyprctl", "hyprsunset", "temperature", String(kelvin)];
        nightIpc.running = true;
    }
    function nightFail(why: string, now: bool): void {
        if (nightTries >= nightDelays.length) {
            nightError = why;
            return;
        }
        nightTries += 1;
        if (now) {
            if (nightProc.running) {
                nightStopping = true;
                nightProc.running = false;       // its exit starts the new one
            } else {
                nightStart();
            }
            return;
        }
        nightRetry.interval = nightDelays[nightTries - 1];
        nightRetry.restart();
    }
    Process {
        id: nightProc
        environment: ({ HOME: root.nightHome, XDG_CONFIG_HOME: root.nightHome })
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("✖"))
                    root.nightSaid = line.replace(/^✖\s*/, "").replace(/\.\s*$/, "");
            }
        }
        stderr: SplitParser {
            onRead: line => {
                if (line.startsWith("✖"))
                    root.nightSaid = line.replace(/^✖\s*/, "").replace(/\.\s*$/, "");
            }
        }
        onStarted: {
            root.nightPid = Number(processId ?? 0);
            nightHealthy.restart();
        }
        onExited: (code, status) => {
            const pid = root.nightPid;
            const planned = root.nightStopping;
            root.nightStopping = false;
            root.nightPid = 0;
            nightHealthy.stop();
            if (pid > 0 && !nightForget.running) {
                nightForget.command = ["sh", "-c", '[ "$(cat "$1" 2>/dev/null)" = "$2" ] && rm -f "$1"; true',
                    "sh", root.nightPidFile, String(pid)];
                nightForget.running = true;
            }
            if (root.nightWanted === 0)
                return;
            if (planned) {
                root.nightStart();
                return;
            }
            const said = root.nightSaid !== "" ? root.nightSaid.charAt(0).toLowerCase() + root.nightSaid.slice(1)
                : `hyprsunset exited with ${code}`;
            console.info(`compositor: hyprsunset exited with ${code}${root.nightSaid !== "" ? ": " + root.nightSaid : ""}`);
            root.nightFail(said, false);
        }
    }
    Process {
        id: nightIpc
        property int kelvin: 0
        stdout: StdioCollector {
            onStreamFinished: {
                const reply = this.text.trim();
                if (reply === "ok") {
                    if (nightProc.running && !root.nightStopping)
                        root.nightKelvin = nightIpc.kelvin;
                } else if (nightProc.running && !root.nightStopping && root.nightWanted > 0) {
                    // Ours is alive but its socket is gone or someone else's (probe S3): start it again.
                    console.info(`compositor: hyprsunset IPC answered "${reply.split("\n")[0]}", restarting it`);
                    root.nightFail("its control socket stopped answering", true);
                }
                if (root.nightIpcAgain) {
                    root.nightIpcAgain = false;
                    Qt.callLater(root.nightApply);
                }
            }
        }
    }
    Process {
        id: nightForget
    }
    // A shell killed hard (no QProcess to stop its child) leaves its hyprsunset running: the PID file
    // names it, and `comm` must still say hyprsunset (a PID reused by another program stays alone).
    Process {
        id: nightOrphan
        command: ["sh", "-c", 'p=$(cat "$1" 2>/dev/null); '
            + 'if [ -n "$p" ] && [ "$(cat /proc/$p/comm 2>/dev/null)" = hyprsunset ]; then kill "$p"; '
            + 'for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done; '
            + 'echo "$p"; fi; rm -f "$1"', "sh", root.nightPidFile]
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() !== "")
                    console.info(`compositor: stopped an orphan hyprsunset of the product (${this.text.trim()})`);
            }
        }
        onExited: {
            root.nightReady = true;
            root.nightApply();
        }
    }
    Timer {
        id: nightRetry
        onTriggered: if (root.nightWanted > 0 && !nightProc.running) root.nightStart()
    }
    // Alive for 15 s: a later exit is a new failure, with its own tries.
    Timer {
        id: nightHealthy
        interval: 15000
        onTriggered: if (nightProc.running && root.nightError === "") root.nightTries = 0
    }

    // A scale change alone (`hyprctl eval 'hl.monitor(…)'`, as `lab/profile` does) raises no event
    // that reaches onRawEvent, so the scales went stale until the next monitor query. It does change
    // the screen's logical size or pixel ratio: re-read the monitors then.
    Variants {
        model: Quickshell.screens

        QtObject {
            required property var modelData
            readonly property string geometry: `${modelData.width}x${modelData.height}@${modelData.devicePixelRatio}`
            onGeometryChanged: scaleQuery.restart()
        }
    }
    Timer {
        id: scaleQuery
        interval: 100
        onTriggered: root.readMonitors()
    }

    // Quickshell updates its objects while handling the event, so signal after it.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            Qt.callLater(root.changed);
            if (event.name === "configreloaded")       // spec 021 (front A); activelayout: fix-kblayout's read below
                root.readKeyboardLayoutIndex();
            if (event.name === "submap")
                root.submap = String(event.data ?? "");
            if (event.name === "activewindowv2")       // "<address>", or nothing with no window in focus
                root.nothingFocused = String(event.data ?? "").replace(/,/g, "").trim() === "";
            if (event.name.startsWith("monitor") || event.name.startsWith("focusedmon"))
                root.readMonitors();
            // spec 018: the compositor side restores 1 s after the last screen event; read after it.
            if ((event.name.startsWith("monitoradded") || event.name.startsWith("monitorremoved")) && root.displaysWatching)
                displaysAfterEvent.restart();
            // fix-kblayout: the active layout, remembered (a reload's reset is not remembered)
            if (event.name === "activelayout")
                root.readDevices();
            if (event.name === "configreloaded") {
                root.layoutHold = true;
                layoutReloadGuard.restart();
                root.readLockRestore();                // spec 017: the person's file may have changed it
                root.displaysQuietUntil = Date.now() + 1500;     // spec 018: no repl while configerrors are read
                if (root.displaysWatching)
                    displaysAfterEvent.restart();
                root.readConfig("reload");             // spec 019 (R1): the file's values, before any reapply
                root.readMonitors();
                windowsTimer.restart();
            }
            // spec 019, luz-noturna (FR-063): the temperature again after a reload and on a new screen
            if (event.name === "configreloaded" || event.name === "monitoradded")
                root.nightLightRefresh();
            if (root.windowEvents.includes(event.name))
                windowsTimer.restart();
            // spec 008: full screen (R10, R11)
            if (event.name === "fullscreen" || event.name.startsWith("activewindow") || event.name.startsWith("workspace")
                    || event.name === "closewindow")
                root.refreshFullscreen();
        }
    }

    // --- the windows (spec 007 frente B, T030; research R7) -----------------------------------------
    // The raw events after which the windows or workspaces may have changed. A monitor event also
    // re-reads them (a window's monitor, the workspaces' owner).
    readonly property var windowEvents: [
        "openwindow", "closewindow", "movewindow", "movewindowv2", "windowtitle", "windowtitlev2",
        "changefloatingmode", "workspace", "workspacev2", "createworkspace", "createworkspacev2",
        "destroyworkspace", "destroyworkspacev2", "moveworkspace", "moveworkspacev2",
        "renameworkspace", "activewindowv2", "fullscreen", "activespecial", "activespecialv2",
        "monitoradded", "monitoraddedv2", "monitorremoved", "monitorremovedv2"
    ]
    Timer {
        id: windowsTimer
        interval: 50
        onTriggered: {
            // A read still running when a new burst ends: read again once it is done.
            if (clientsQuery.running || workspacesQuery.running) {
                root.readAgain = true;
                return;
            }
            clientsQuery.running = true;
            workspacesQuery.running = true;
        }
    }
    property bool readAgain: false

    // One window from `hyprctl clients -j`: rect relative to its monitor, in logical px.
    function windowOf(c: var): var {
        const mon = String(monitorNames[String(c.monitor)] ?? "");
        const m = monitors.find(x => x.name === mon);
        const wsId = Number(c.workspace?.id ?? 0);
        const wsName = String(c.workspace?.name ?? wsId);
        const special = wsId < 0 || wsName.startsWith("special");
        const at = Array.isArray(c.at) ? c.at : [0, 0];
        const size = Array.isArray(c.size) ? c.size : [1, 1];
        const rect = {
            x: Math.round(Number(at[0]) - (m?.x ?? 0)),
            y: Math.round(Number(at[1]) - (m?.y ?? 0)),
            w: Math.max(1, Math.round(Number(size[0]) || 1)),
            h: Math.max(1, Math.round(Number(size[1]) || 1))
        };
        const order = Number(c.focusHistoryID);
        const id = String(c.address ?? "");
        return {
            id: id, address: id, appClass: String(c.class ?? ""), title: String(c.title ?? ""),
            workspaceKey: String(wsId), workspace: special ? -1 : wsId, workspaceName: wsName,
            monitor: mon, floating: c.floating === true, focused: order === 0,
            focusOrder: Number.isInteger(order) && order >= 0 ? order : 999, fullscreen: Number(c.fullscreen) > 0,
            rect: rect, column: null, x: rect.x, y: rect.y, w: rect.w, h: rect.h
        };
    }

    Process {
        id: clientsQuery
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list;
                try {
                    list = JSON.parse(text);
                    if (!Array.isArray(list))
                        throw new Error("not a list");
                } catch (e) {
                    console.warn(`compositor: hyprctl clients -j unreadable (${e}), keeping the last ${root.windows.length} windows`);
                    return;
                }
                const next = list.filter(c => c && c.mapped !== false && root.validId(String(c.address ?? "")))
                    .map(c => root.windowOf(c));
                root.windowsRead = true;
                if (JSON.stringify(next) !== JSON.stringify(root.windows)) {
                    root.windows = next;
                    root.changed();
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0)
                console.warn(`compositor: hyprctl clients -j exited with ${code}, keeping the last windows`);
            if (root.readAgain && !workspacesQuery.running) {
                root.readAgain = false;
                windowsTimer.restart();
            }
        }
    }

    Process {
        id: workspacesQuery
        command: ["hyprctl", "workspaces", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const out = {};
                    for (const ws of JSON.parse(text))
                        out[String(ws.id)] = String(ws.monitor ?? "");
                    if (JSON.stringify(out) !== JSON.stringify(root.workspaceMonitors))
                        root.workspaceMonitors = out;
                } catch (e) {
                    console.warn(`compositor: hyprctl workspaces -j unreadable (${e}), keeping the last workspaces`);
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0)
                console.warn(`compositor: hyprctl workspaces -j exited with ${code}, keeping the last workspaces`);
            if (root.readAgain && !clientsQuery.running) {
                root.readAgain = false;
                windowsTimer.restart();
            }
        }
    }
    // The windows' monitors and rects depend on the monitors: read them again when those change.
    onMonitorsChanged: windowsTimer.restart()
}
