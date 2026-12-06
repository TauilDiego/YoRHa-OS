pragma Singleton

import QtQuick
import Quickshell

// spec 021: the tray (contracts/servicos.md "Tray", data-model "Item da bandeja"). Items ordered by `id`, Passive left
// out, each Pinned / Drawer (a new app's default) / Hidden, kept by id in $XDG_STATE_HOME/yorha-shell/tray.json.
// FRONT 0 SKELETON: the whole interface and the whole fixture path (domain `tray`: { items: [{ id, title, status, icon,
// hasMenu, onlyMenu, menu }], places: { id: place } }; with it nothing touches D-Bus and nothing is written). The real
// path (SystemTray.items, tray.json, the actions) is empty here: front C.
Singleton {
    id: root

    readonly property bool fixture: Fixtures.has("tray")
    readonly property var f: fixture ? (Fixtures.get("tray") ?? {}) : ({})

    readonly property bool enabled: Settings.valueOf("bar.tray") === true
    readonly property bool iconsInk: Settings.valueOf("bar.trayIcons") === "ink"
    property bool drawerOpen: false              // written by TrayArea (front C)

    // places set in memory (fixture), or read from tray.json (front C)
    property var places: ({})
    readonly property var placeOfId: Object.assign({}, fixture ? (f.places ?? {}) : {}, places)

    // [{ id, title, status, place, icon, hasMenu, onlyMenu, live }], by id
    readonly property var items: {
        const src = fixture ? (Array.isArray(f.items) ? f.items : []) : [];   // real path: front C
        return src.filter(i => i && typeof i.id === "string" && i.status !== "passive")
            .map(i => ({
                id: i.id,
                title: String(i.title ?? i.id),
                status: i.status === "attention" ? "attention" : "active",
                place: ["pinned", "drawer", "hidden"].includes(placeOfId[i.id]) ? placeOfId[i.id] : "drawer",
                icon: String(i.icon ?? ""),
                hasMenu: i.hasMenu === true,
                onlyMenu: i.onlyMenu === true,
                live: true
            }))
            .sort((a, b) => a.id.localeCompare(b.id));
    }
    readonly property var pinned: items.filter(i => i.place === "pinned").map(i => i.id)
    readonly property var drawer: items.filter(i => i.place === "drawer").map(i => i.id)
    readonly property var known: items.map(i => i.id)    // + the hidden ones kept in tray.json (front C)
    readonly property bool attention: !drawerOpen && items.some(i => i.place === "drawer" && i.status === "attention")

    function setPlace(id: string, place: string): void {
        if (!["pinned", "drawer", "hidden"].includes(place))
            return;
        const next = Object.assign({}, places);
        next[id] = place;
        places = next;                               // fixture: memory only; real: tray.json (front C)
    }
    function activate(id: string): void { console.info(`tray: activate ${id}${fixture ? " (fixture)" : ""}`); }
    function secondary(id: string): void { console.info(`tray: secondaryActivate ${id}${fixture ? " (fixture)" : ""}`); }
    function scroll(id: string, delta: int): void { console.info(`tray: scroll ${id} ${delta}${fixture ? " (fixture)" : ""}`); }
    // The SystemTrayItem, only for TrayMenu's QsMenuOpener; null under a fixture (the menu comes from `menuOf`)
    function item(id: string): var { return null; }
    function menuOf(id: string): var {
        const i = fixture && Array.isArray(f.items) ? f.items.find(x => x?.id === id) : null;
        return Array.isArray(i?.menu) ? i.menu : [];
    }
    // FR-031: read when the tooltip opens, never bound
    function tooltip(id: string): var {
        const i = fixture && Array.isArray(f.items) ? f.items.find(x => x?.id === id) : null;
        return i ? { title: String(i.tooltipTitle ?? i.title ?? i.id), text: String(i.tooltipText ?? "") } : { title: "", text: "" };
    }
    function dump(): var {
        return { enabled: enabled, fixture: fixture, drawerOpen: drawerOpen, attention: attention, pinned: pinned, drawer: drawer,
                 items: items.map(i => ({ id: i.id, title: i.title, status: i.status, place: i.place })) };
    }
}
