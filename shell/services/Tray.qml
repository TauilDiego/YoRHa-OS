pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray

// spec 021: the tray (contracts/servicos.md "Tray", data-model "Item da bandeja"). Items ordered by `id`, Passive left
// out (probe T1: Passive items do come in SystemTray.items), each Pinned / Drawer (a new app's default) / Hidden, kept
// by id in $XDG_STATE_HOME/yorha-shell/tray.json ({ version: 1, apps: { id: { state, title, seen } } }, atomic writes).
// Fixture path (domain `tray`: { items: [{ id, title, status, icon, hasMenu, onlyMenu, menu, tooltipTitle, tooltipText }],
// places: { id: place } }): nothing touches D-Bus (SystemTray is never read, so the shell doesn't even become the
// watcher) and nothing is written. Real path (front C): SystemTray.items, the item's own actions, tray.json.
// FR-031: nothing here binds to tooltipTitle / tooltipDescription; `tooltip(id)` reads them when the tip opens.
// FR-025 (probe T2): an app that registered once with a watcher that is gone only comes back if it registers again.
Singleton {
    id: root

    readonly property bool fixture: Fixtures.has("tray")
    readonly property var f: fixture ? (Fixtures.get("tray") ?? {}) : ({})

    readonly property bool enabled: Settings.valueOf("bar.tray") === true
    readonly property bool iconsInk: Settings.valueOf("bar.trayIcons") === "ink"
    property bool drawerOpen: false              // written by TrayArea (and `tray drawer` over IPC)
    property string drawerScreen: ""             // the bar whose drawer is open ("" = every bar: IPC)
    property var tip: null                       // the tip shown now { id, title, text, screen } (TrayArea), for the dump
    // For the dump and the checks: what each icon draws (ink, color, fallback; TrayIcon) and the drawer's last times
    // (Date.now() ms, TrayArea): hoverAt (the pointer reached the arrow), openAt (the drawer starts to open), doneAt (all
    // in), leaveAt (the pointer left the arrow and the drawer), closeAt (it starts to fold), closedAt (folded).
    property var drawn: ({})
    property var drawerTimes: ({})
    function noteDrawn(id: string, how: string): void {
        if (drawn[id] === how)
            return;
        const d = Object.assign({}, drawn);
        d[id] = how;
        drawn = d;
    }
    function noteDrawer(what: string): void {
        const t = Object.assign({}, drawerTimes);
        t[what] = Date.now();
        if (what === "hoverAt")
            for (const k of ["openAt", "doneAt", "leaveAt", "closeAt", "closedAt"])
                delete t[k];
        drawerTimes = t;
    }

    // What was set in this session (fixture: memory only; real: also written to tray.json)
    property var places: ({})
    // tray.json's apps, as read and as kept since: { id: { state, title, seen } } (real path only)
    property var saved: ({})
    readonly property var placeOfId: {
        const out = {};
        if (fixture)
            Object.assign(out, f.places ?? {});
        else
            for (const id in saved)
                out[id] = saved[id]?.state;
        return Object.assign(out, places);
    }

    // The live SystemTrayItems (no Passive). Never touched under a fixture.
    // (also while a fixture named at startup is still being read: SystemTray read once makes the shell the watcher, FR-069)
    readonly property bool fixturePending: Fixtures.source !== "" && !Fixtures.active
    readonly property var liveItems: fixture || fixturePending ? [] : SystemTray.items.values.filter(i => i && i.id !== "" && i.status !== Status.Passive)

    function placeOf(id: string): string {
        const p = placeOfId[id];
        return ["pinned", "drawer", "hidden"].includes(p) ? p : "drawer";
    }
    function iconUrl(icon: var): string {
        const s = String(icon ?? "");
        if (s === "")
            return "";
        return s.includes("://") || s.startsWith("/") ? s : "image://icon/" + s;
    }

    // [{ id, title, status, place, icon, hasMenu, onlyMenu, live }], by id; `live` false = only known from tray.json
    // (a hidden app that is not running: listed in TRAY, never on the bar)
    readonly property var items: {
        let out;
        if (fixture) {
            const src = Array.isArray(f.items) ? f.items : [];
            out = src.filter(i => i && typeof i.id === "string" && i.status !== "passive")
                .map(i => ({
                    id: i.id,
                    title: String(i.title ?? i.id),
                    status: i.status === "attention" ? "attention" : "active",
                    place: placeOf(i.id),
                    icon: i.icon === "broken" ? "image://icon/yorha-tray-missing-icon" : iconUrl(i.icon),
                    hasMenu: i.hasMenu === true,
                    onlyMenu: i.onlyMenu === true,
                    live: true
                }));
        } else {
            out = liveItems.map(i => ({
                id: i.id,
                title: i.title !== "" ? i.title : i.id,
                status: i.status === Status.NeedsAttention ? "attention" : "active",
                place: placeOf(i.id),
                icon: String(i.icon ?? ""),
                hasMenu: i.hasMenu === true,
                onlyMenu: i.onlyMenu === true,
                live: true
            }));
            const liveIds = out.map(i => i.id);
            for (const id in saved)
                if (!liveIds.includes(id) && saved[id]?.state === "hidden")
                    out.push({ id: id, title: String(saved[id]?.title || id), status: "active", place: "hidden", icon: "",
                               hasMenu: false, onlyMenu: false, live: false });
        }
        return out.sort((a, b) => a.id.localeCompare(b.id));
    }
    // id -> entry, for the delegates kept by id (FR-029: never by index)
    readonly property var byId: {
        const m = {};
        for (const i of items)
            m[i.id] = i;
        return m;
    }
    readonly property var pinned: items.filter(i => i.live && i.place === "pinned").map(i => i.id)
    readonly property var drawer: items.filter(i => i.live && i.place === "drawer").map(i => i.id)
    readonly property var known: items.map(i => i.id)
    readonly property bool attention: !drawerOpen && items.some(i => i.live && i.place === "drawer" && i.status === "attention")

    function setPlace(id: string, place: string): void {
        if (!["pinned", "drawer", "hidden"].includes(place))
            return;
        const next = Object.assign({}, places);
        next[id] = place;
        places = next;
        if (fixture)
            return;                                  // fixture: memory only
        const s = Object.assign({}, saved);
        s[id] = Object.assign({ title: byId[id]?.title ?? id, seen: new Date().toISOString() }, s[id] ?? {}, { state: place });
        saved = s;
        writeSoon();
    }
    // Real item for an id (only for the actions and TrayMenu's QsMenuOpener); null under a fixture or when gone.
    function item(id: string): var {
        if (fixture)
            return null;
        return liveItems.find(i => i.id === id) ?? null;
    }
    function activate(id: string): void {
        if (fixture) {
            console.info(`tray: activate ${id} (fixture)`);
            return;
        }
        item(id)?.activate();
    }
    function secondary(id: string): void {
        if (fixture) {
            console.info(`tray: secondaryActivate ${id} (fixture)`);
            return;
        }
        item(id)?.secondaryActivate();
    }
    function scroll(id: string, delta: int): void {
        if (fixture) {
            console.info(`tray: scroll ${id} ${delta} (fixture)`);
            return;
        }
        item(id)?.scroll(delta, false);
    }
    // The fixture's menu: [{ id, text, separator, check, checked, submenu, enabled }]; [] on the real path (QsMenuOpener)
    function menuOf(id: string): var {
        const i = fixture && Array.isArray(f.items) ? f.items.find(x => x?.id === id) : null;
        return Array.isArray(i?.menu) ? i.menu : [];
    }
    // Plain text (FR-031): the tooltip may carry markup.
    function plain(t: var): string {
        return String(t ?? "").replace(/<br\s*\/?>/gi, " ").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
    }
    // FR-031: read when the tooltip opens, never bound
    function tooltip(id: string): var {
        if (fixture) {
            const i = Array.isArray(f.items) ? f.items.find(x => x?.id === id) : null;
            return i ? { title: plain(i.tooltipTitle ?? i.title ?? i.id), text: plain(i.tooltipText ?? "") } : { title: "", text: "" };
        }
        const it = item(id);
        if (!it)
            return { title: "", text: "" };
        const t = plain(it.tooltipTitle);
        return { title: t !== "" ? t : plain(it.title !== "" ? it.title : it.id), text: plain(it.tooltipDescription) };
    }
    function dump(): var {
        return { enabled: enabled, fixture: fixture, drawerOpen: drawerOpen, attention: attention, pinned: pinned, drawer: drawer,
                 known: known, tip: tip, writeError: writeError, drawerTimes: drawerTimes,
                 items: items.map(i => ({ id: i.id, title: i.title, status: i.status, place: i.place, live: i.live, icon: i.icon, hasMenu: i.hasMenu, onlyMenu: i.onlyMenu,
                                       drawn: drawn[i.id] ?? "" })) };
    }

    // --- tray.json (real path) --------------------------------------------------------------------------
    // A new app is written once, in the drawer (FR-074: the product decides only the first time); a title that changed
    // is kept up to date. Nothing is ever removed: a hidden app stays hidden when it comes back (US3.5).
    onLiveItemsChanged: {
        if (fixture)
            return;
        let s = null;
        for (const i of liveItems) {
            const title = i.title !== "" ? i.title : i.id;
            const had = saved[i.id];
            if (had && had.title === title)
                continue;
            s = s ?? Object.assign({}, saved);
            s[i.id] = Object.assign({ state: "drawer", seen: new Date().toISOString() }, had ?? {}, { title: title });
        }
        if (s) {
            saved = s;
            writeSoon();
        }
    }
    property string writeError: ""
    function load(): void {
        if (fixture)
            return;
        let o = {};
        try {
            o = JSON.parse(stateFile.text() || "{}");
        } catch (e) {
            console.warn(`tray: ${Product.statePath("tray.json")} is not valid JSON; starting from an empty tray state`);
            o = {};
        }
        const apps = o && typeof o.apps === "object" && o.apps !== null ? o.apps : {};
        const s = {};
        for (const id in apps) {
            const a = apps[id];
            if (a && typeof a === "object")
                s[id] = { state: ["pinned", "drawer", "hidden"].includes(a.state) ? a.state : "drawer",
                          title: String(a.title ?? id), seen: String(a.seen ?? "") };
        }
        saved = s;
    }
    function writeSoon(): void {
        writeTimer.restart();
    }
    Timer {
        id: writeTimer
        interval: 250
        onTriggered: {
            if (root.fixture)
                return;
            stateFile.setText(JSON.stringify({ version: 1, apps: root.saved }, null, 2) + "\n");
        }
    }
    FileView {
        id: stateFile
        path: root.fixture ? "" : Product.statePath("tray.json")
        blockLoading: true
        printErrors: false                       // no file until the first app shows up
        atomicWrites: true
        onSaveFailed: err => {
            root.writeError = String(err);
            console.warn(`tray: could not write ${path}: ${err}`);
        }
        onSaved: root.writeError = ""
    }
    Component.onCompleted: load()
    onFixtureChanged: {
        places = {};
        load();
    }
}
