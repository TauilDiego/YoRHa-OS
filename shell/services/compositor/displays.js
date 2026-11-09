.pragma library

// spec 018 (contracts/adaptador.md, data-model.md): the shapes of the DISPLAYS tab's data, shared by
// the Hyprland backend (from `hyprctl monitors all -j` and the compositor side's status()) and the
// facade's fixtures (the `monitors` and `displays` domains). Pure functions: nothing here talks to a
// compositor.

// The menu's own fields of a rule; the person's other fields (VRR and the rest) never reach the shell (FR-011).
var MENU_FIELDS = ["mode", "scale", "position", "transform", "disabled", "mirror"];

// A screen's name the compositor would take, in a command (the backend checks it again).
function validName(name) {
    return /^[A-Za-z0-9_.:-]+$/.test(String(name));
}

// "1920x1080@60.00Hz" (monitors all -j), "1920x1080@60" or { w, h, hz } → { w, h, hz, preferred }, or null.
function parseMode(m) {
    if (m && typeof m === "object")
        return Number.isFinite(Number(m.w)) ? { w: Number(m.w), h: Number(m.h), hz: Number(m.hz) || 0, preferred: m.preferred === true } : null;
    var r = /^(\d+)x(\d+)(?:@([\d.]+))?/.exec(String(m));
    return r ? { w: Number(r[1]), h: Number(r[2]), hz: r[3] ? Number(r[3]) : 0, preferred: false } : null;
}

// The text Hyprland takes for a mode: the rate as the list has it (FR-007).
function modeText(mode) {
    var m = parseMode(mode);
    return m ? m.w + "x" + m.h + "@" + Number(m.hz.toFixed(3)) : "";
}

function isEmbedded(name) {
    return /^(eDP|LVDS|DSI)-/.test(String(name));
}

// Logical size: physical ÷ scale, rounded, swapped standing up (FR-015).
function logical(w, h, scale, transform) {
    var s = Number(scale) > 0 ? Number(scale) : 1;
    var lw = Math.floor(Number(w) / s + 0.5), lh = Math.floor(Number(h) / s + 0.5);
    return (Number(transform) % 2) === 1 ? { lw: lh, lh: lw } : { lw: lw, lh: lh };
}

// Ids (FR-044): the description; without one, the port; two with the same description, "<desc>@<port>".
function assignIds(screens) {
    var count = {};
    screens.forEach(function (s) { if (s.description) count[s.description] = (count[s.description] || 0) + 1; });
    screens.forEach(function (s) {
        if (s.id)
            return;
        s.id = !s.description ? s.name : count[s.description] > 1 ? s.description + "@" + s.name : s.description;
    });
    return screens;
}

function setOf(screens) {
    var ids = screens.map(function (s) { return s.id; }).sort();
    return { key: ids.join("|"), ids: ids };
}

// Only the menu's fields of the person's rule, for the CONFIG mark and the options' sentence (FR-040).
function fileRuleOf(rule) {
    if (!rule || typeof rule !== "object")
        return null;
    var fields = {};
    var src = rule.fields || {};
    MENU_FIELDS.forEach(function (k) { if (src[k] !== undefined) fields[k] = src[k]; });
    return { output: String(rule.output || ""), how: String(rule.how || ""), fields: fields };
}

// One screen from an entry of `hyprctl monitors all -j` (or the fixture's `monitors`, which has the same
// names). `idName` maps a monitor id to its name: mirrorOf comes as the source's id (S5).
function screenFromMonitor(m, idName) {
    var name = String(m.name || "");
    var mirror = m.mirrorOf === undefined || m.mirrorOf === null ? "none" : String(m.mirrorOf);
    var scale = Number(m.scale) || 1, transform = Number(m.transform) || 0;
    var size = logical(m.width, m.height, scale, transform);
    var modes = (Array.isArray(m.availableModes) ? m.availableModes : []).map(parseMode).filter(function (x) { return x !== null; });
    return {
        id: m.id !== undefined && typeof m.id === "string" ? m.id : "",
        name: name,
        description: String(m.description || ""),
        make: String(m.make || ""),
        model: String(m.model || ""),
        serial: String(m.serial || ""),
        embedded: m.embedded === undefined ? isEmbedded(name) : m.embedded === true,
        enabled: m.disabled !== true,
        mirrorOf: mirror === "none" || mirror === "" ? "" : (idName[mirror] || mirror),
        mode: { w: Number(m.width) || 0, h: Number(m.height) || 0, hz: Number(m.refreshRate) || 0 },
        modes: modes,
        scale: scale,
        transform: transform,
        x: Number(m.x) || 0,
        y: Number(m.y) || 0,
        lw: size.lw,
        lh: size.lh,
        focused: m.focused === true,
        saved: null,
        fileRule: null,
        substitute: null
    };
}

function screensFromMonitors(list) {
    var all = Array.isArray(list) ? list : [];
    var idName = {};
    all.forEach(function (m) { if (m && m.id !== undefined) idName[String(m.id)] = String(m.name); });
    return all.filter(function (m) { return m && m.name; }).map(function (m) { return screenFromMonitor(m, idName); });
}

// The status the shell keeps (DisplaysStatus): `lua` is the compositor side's status() (or null), `all`
// the `monitors all -j` read at the same time. The live fields come from `all`; the product's (id, saved,
// fileRule, substitute, set, main, trial) from `lua`, by port name.
function merge(lua, all, base) {
    var screens = screensFromMonitors(all);
    var byName = {};
    (lua && Array.isArray(lua.screens) ? lua.screens : []).forEach(function (s) { byName[s.name] = s; });
    screens.forEach(function (s) {
        var l = byName[s.name];
        if (!l)
            return;
        s.id = String(l.id || "");
        s.saved = l.saved && typeof l.saved === "object" ? l.saved : null;
        s.fileRule = fileRuleOf(l.fileRule);
        s.substitute = l.substitute || null;
        if (Array.isArray(l.modes))
            s.modes.forEach(function (md) {
                md.preferred = l.modes.some(function (x) { return x.preferred && x.w === md.w && x.h === md.h && Math.abs(x.hz - md.hz) < 0.01; });
            });
    });
    assignIds(screens);
    return Object.assign({}, base, {
        available: base.available,
        reason: base.reason,
        version: lua ? String(lua.version || "") : "",
        set: lua && lua.set ? { key: String(lua.set.key || ""), ids: Array.isArray(lua.set.ids) ? lua.set.ids : [] } : setOf(screens),
        screens: screens,
        main: lua ? String(lua.main || "") : "",
        trial: lua && lua.trial ? lua.trial : null,
        drift: [],
        lastRestore: lua ? (lua.lastRestore || null) : null,
        lastRevert: lua ? (lua.lastRevert || null) : null,      // FR-026: refused { screen, asked, got }
        stateFile: lua ? String(lua.stateFile || "ok") : "",
        stateError: lua ? String(lua.stateError || "") : "",
        base: lua ? (lua.base || null) : null,
        configErrors: lua && lua.sync ? Number(lua.sync.errors) || 0 : 0
    });
}

function empty(reason) {
    return {
        available: false, reason: String(reason || ""), version: "", set: { key: "", ids: [] }, screens: [], main: "",
        trial: null, drift: [], lastRestore: null, lastRevert: null, stateFile: "", stateError: "", base: null, configErrors: 0
    };
}

// The arrangement of a try as a Lua literal, every name and value checked: "" when one is wrong (then
// nothing is sent). arrangement = { screens: { "<port>": { mode, scale, position, transform, disabled,
// mirror } }, main: "<port>" }.
function luaArrangement(arrangement) {
    var a = arrangement || {};
    var screens = a.screens || {};
    var parts = [];
    var names = Object.keys(screens);
    for (var i = 0; i < names.length; i++) {
        var name = names[i], f = screens[name] || {}, fields = [];
        if (!validName(name))
            return "";
        var keys = Object.keys(f);
        for (var j = 0; j < keys.length; j++) {
            var k = keys[j], v = f[k];
            if (k === "mode") {
                var t = typeof v === "string" ? v : modeText(v);
                if (!/^(\d+x\d+(@[\d.]+)?|preferred|highres|highrr)$/.test(t))
                    return "";
                fields.push('mode = "' + t + '"');
            } else if (k === "scale") {
                if (!(typeof v === "number" && isFinite(v) && v > 0 && v <= 10))
                    return "";
                fields.push("scale = " + v);
            } else if (k === "position") {
                var p = typeof v === "string" ? v : (v && Number.isInteger(v.x) && Number.isInteger(v.y) ? v.x + "x" + v.y : "");
                if (!/^-?\d+x-?\d+$/.test(p))
                    return "";
                fields.push('position = "' + p + '"');
            } else if (k === "transform") {
                if (!(Number.isInteger(v) && v >= 0 && v <= 7))
                    return "";
                fields.push("transform = " + v);
            } else if (k === "disabled") {
                if (typeof v !== "boolean")
                    return "";
                fields.push("disabled = " + v);
            } else if (k === "mirror") {
                if (!(v === "none" || validName(v)))
                    return "";
                fields.push('mirror = "' + v + '"');
            } else {
                return "";
            }
        }
        parts.push('["' + name + '"] = { ' + fields.join(", ") + " }");
    }
    var main = "";
    if (a.main !== undefined && a.main !== null && a.main !== "") {
        if (!validName(a.main))
            return "";
        main = ', main = "' + a.main + '"';
    }
    return "{ screens = { " + parts.join(", ") + " }" + main + " }";
}
