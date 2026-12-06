pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../ds/composites"
import "../popup/contents"
import "../services"
import "../strings"

// The settings pop-up's body (spec 003): the categories on the left, the category's options in
// the middle and, on the right, a card about what has the focus; the key hints go to the
// pop-up's footer through `keys`. Laid out in game px of the 1612×908 panel frame times `s`
// (contracts/components.md); with `stretch`, the columns' x and widths follow the page's width.
// One focus, in one of two columns (FR-010, research R8):
//   categories  ↑↓ move (wrapping) and show that category's options at once; → or Enter go to
//               the first option; Esc closes.
//   options     ↑↓ move (wrapping); ←→ change a value that changes; ← on a row that doesn't
//               (action, info, dimmed) goes back; Enter toggles / advances / runs; Esc goes back.
// The mouse moves the focus too (FR-011): hovering an item focuses it (a category also shows its
// options), a click on a category enters its options, a click on an option is its Enter.
FocusScope {
    id: root

    property real s: 1
    property int category: 0
    property string column: "categories"        // "categories" | "options"
    property int option: 0
    // spec 007 (the pause menu's SYSTEM tab): where the lists start (game px; their captions sit 34
    // above), and hints added to the footer's keys.
    property real startY: 170
    property var extraKeys: []
    // spec 013: the columns come from the page's own width, in the frame's proportions (the
    // full-screen menu), as PickerLayout.stretch does on the other tabs.
    property bool stretch: false

    signal closeRequested()
    signal leaving()                             // the close that follows is an action's (as APPS's)

    readonly property var cats: SettingsModel.visibleCategories     // spec 019 (FR-045)
    readonly property var cat: cats.length > 0 ? cats[Math.max(0, Math.min(category, cats.length - 1))] : null
    readonly property string categoryId: cat?.id ?? ""          // spec 015 (PauseMenu: SYSTEM › Updates shown)
    readonly property string catId: cat?.id ?? ""
    // spec 008: live notifications options take their texts and values from NotifyPrefs (resolve).
    readonly property var opts: (cat?.options ?? []).map(o => SettingsModel.resolve(o))
    readonly property var opt: column === "options" && option < opts.length ? (opts[option] ?? null) : null

    // --- spec 020 (front 0, contracts/pane.md): a category with "pane" has a live list under its rows ---
    // (Network's networks, Bluetooth's devices). `option` runs over the rows and then the list's items;
    // the pane objects (front A: NetworkPane, front B: BluetoothPane) say what the list shows and does.
    readonly property NetworkPane netPane: NetworkPane {
        active: root.visible && root.catId === "network"
    }
    readonly property BluetoothPane btPane: BluetoothPane {
        active: root.visible && root.catId === "bluetooth"
    }
    readonly property var pane: cat?.pane === "network" ? netPane : cat?.pane === "bluetooth" ? btPane : null
    readonly property int paneCount: pane ? pane.rows.length : 0
    // --- spec 021 (front 0, contracts/catalogo.md): the two row panes of SYSTEM › Top bar ----------------
    // Enter on Tray apps / City opens its pane (front C: TrayAppsPane, front D: CityPane); while one is open it
    // takes every key, and Esc (or ← in the pane) gives the focus back to its row. Tray apps draws its rows under the
    // page's rows (trayRows, below); City draws its window over the page (host).
    readonly property TrayAppsPane trayAppsPane: TrayAppsPane {
        active: root.visible && root.rowPane === "tray"
        onCloseRequested: root.closeRowPane()
    }
    readonly property CityPane cityPane: CityPane {
        active: root.visible && root.rowPane === "city"
        host: root                               // the pane's window is drawn over the page
        onCloseRequested: root.closeRowPane()
    }
    property string rowPane: ""                  // "" | "tray" | "city"
    readonly property var rowPaneObject: rowPane === "tray" ? trayAppsPane : rowPane === "city" ? cityPane : null
    function openRowPane(which: string): void {
        if (which === "tray" || which === "city")
            rowPane = which;
    }
    function closeRowPane(): void {
        rowPane = "";
    }
    Connections {
        target: SettingsModel
        function onPaneRequested(catId: string, optId: string, which: string): void {
            if (root.visible && catId === root.catId)
                root.openRowPane(which);
        }
    }
    onVisibleChanged: if (!visible) closeRowPane()
    readonly property int itemIndex: column === "options" && pane && option >= opts.length ? option - opts.length : -1
    onPaneCountChanged: if (column === "options" && pane && option >= opts.length + paneCount) option = Math.max(0, opts.length + paneCount - 1)
    // FR-003: the cursor stays on the same item when the list re-sorts (a device that connects goes
    // first, a network that connects too), or on the same place when that item is gone.
    readonly property var paneIds: pane ? pane.rows.map(r => r.id) : []
    property string heldId: ""
    onItemIndexChanged: heldId = itemIndex >= 0 ? String(paneIds[itemIndex] ?? "") : ""
    onPaneIdsChanged: {
        if (itemIndex < 0 || heldId === "")
            return;
        const at = paneIds.indexOf(heldId);
        if (at >= 0 && at !== itemIndex)
            option = opts.length + at;
        else if (at < 0)
            heldId = String(paneIds[itemIndex] ?? "");
    }
    readonly property var itemActions: itemIndex >= 0 ? pane.actionsAt(itemIndex) : []
    // The dialog a pane asks for (a password, a pairing code), only while the page shows; a pairing
    // code only on SYSTEM › Bluetooth (front B: the pairing starts there, and leaving it says no).
    readonly property var askPane: !visible ? null : netPane.ask ? netPane : btPane.ask && catId === "bluetooth" ? btPane : null
    property bool actionMenu: false              // the choice pop-up holds a list item's actions
    property var menuActions: []
    // Enter on a list item: one action runs, more open the actions menu glued to the row.
    function activateItem(i: int): void {
        const acts = pane ? pane.actionsAt(i) : [];
        if (acts.length === 0)
            return;
        Sounds.play("confirm");
        if (acts.length === 1) {
            pane.run(i, acts[0].id);
            return;
        }
        const row = live.rowAt(i);
        if (!row)
            return;
        const p = row.mapToItem(root, 0, 0);
        menuActions = acts;
        actionMenu = true;
        choiceMulti = false;
        choiceReadOnly = false;
        choiceCat = "";
        choiceOptId = "";
        choiceIds = null;
        choicePopup.values = acts.map(a => a.label);
        choicePopup.multi = false;
        choicePopup.readOnly = false;
        choicePopup.marked = [];
        choicePopup.current = 0;
        choicePopup.anchorX = p.x + row.width;
        choicePopup.anchorY = p.y;
        choicePopup.anchorH = row.height;
        choicePopup.limitTop = listsY - options.railRoom;
        choicePopup.limitBottom = bottomY;
        choiceId = "actions";
        choicePopup.open = true;
        choicePopup.forceActiveFocus();
        Sounds.play("choiceOpen");
    }
    // The list's state for `pause dump` (check-020).
    function liveState(): var {
        if (!pane)
            return null;
        const r = itemIndex >= 0 ? live.rowAt(itemIndex) : null;
        return {
            pane: cat.pane,
            count: paneCount,
            item: itemIndex,
            rows: pane.rows.map(x => `${x.label} | ${x.text}`),
            actions: itemActions.map(a => a.id),
            empty: paneCount === 0 ? pane.emptyText : "",
            busy: pane.busy,
            scroll: { top: live.list.topRow, visibleRows: live.list.visibleRows, overflows: live.list.overflows },
            list: rectOf(live, 0, 0, live.width, live.height),
            row: r ? rectOf(r, 0, 0, r.width, r.height) : null,
            bottomY: Math.round(root.mapToItem(null, 0, bottomY).y)
        };
    }
    // --- end spec 020 ---------------------------------------------------------------------------------

    // The option list's maps; they re-evaluate when any value changes (SettingsModel.current).
    readonly property var values: {
        const m = {};
        for (const o of opts)
            m[o.id] = SettingsModel.value(catId, o.id);
        return m;
    }
    readonly property var dims: {
        const m = {};
        for (const o of opts)
            m[o.id] = SettingsModel.isDimmed(catId, o.id);
        return m;
    }

    function u(v: real): int {
        return Tokens.px(v, root.s);
    }
    // A horizontal position or width of the 1612 px frame: scaled with `s`, or (stretch) with the width.
    function hx(v: real): int {
        return stretch ? Math.round(v * width / Tokens.space.popupW) : u(v);
    }

    // spec 008 (FR-029, R12): no OSD for a value this page already shows. While the focus is on
    // Sound › Volume or Mute, volume changes show no OSD; on Display › Brightness, brightness ones.
    // Only while the page shows (in the pause menu it stays alive under the other tabs).
    readonly property string focusKey: visible && column === "options" && opt ? catId + "." + opt.id : ""
    function syncOsd(): void {
        Osd.suppress("volume", focusKey === "sound.volume" || focusKey === "sound.mute");
        Osd.suppress("brightness", focusKey === "display.brightness");
    }
    onFocusKeyChanged: syncOsd()
    Component.onDestruction: {
        Osd.suppress("volume", false);
        Osd.suppress("brightness", false);
        SettingsModel.watching = "";
    }
    // spec 019 (R5): which category is on screen, for what raises no event
    readonly property string watchKey: visible ? catId : ""
    onWatchKeyChanged: SettingsModel.watching = watchKey

    // A row whose value ← and → change (toggle, choice, slider, not dimmed).
    function changes(o: var): bool {
        return SettingsModel.hasValue(o) && !SettingsModel.isDimmed(catId, o.id);
    }

    // --- spec 013, front C: the choice pop-up (FR-025 to FR-027) ----------------------------------------
    // Enter (or a click) on a choice of more than 3 values, or on a "multi" option, opens the pop-up
    // glued to the row; ←→ still change a choice's value in place. choiceId is "cat.opt" while it is
    // open. A single choice stores the picked value and closes; a multi one stores its marks when it
    // closes, however it closes (Esc, a click outside).
    property string choiceId: ""
    property string choiceCat: ""
    property string choiceOptId: ""
    property bool choiceMulti: false
    property bool choiceReadOnly: false          // spec 019: a row that `opens` a list, only to read
    // { option, values, selected, multi, checked[], readOnly } or null (the `pause dump`'s `choice`)
    readonly property var choiceState: choiceId === "" ? null : {
        option: choiceId,
        values: choicePopup.values,
        selected: choicePopup.current,
        multi: choiceMulti,
        checked: choiceMulti ? choicePopup.marked : [],
        readOnly: choiceReadOnly
    }

    // spec 019 (US2.6, FR-003): the open pop-up follows a list that changes, and the cursor stays on
    // the same id, or on a row that still exists.
    property var choiceIds: null
    readonly property var choiceLive: choiceId === "" || actionMenu ? null : SettingsModel.popupValues(SettingsModel.find(choiceCat, choiceOptId))
    onChoiceLiveChanged: {
        if (choiceId === "" || choiceMulti || !choiceLive)
            return;
        const ids = SettingsModel.levelIds(SettingsModel.find(choiceCat, choiceOptId));
        const same = JSON.stringify(choiceLive) === JSON.stringify(choicePopup.values) && JSON.stringify(ids) === JSON.stringify(choiceIds);
        if (same)
            return;
        const was = choiceIds ? choiceIds[choicePopup.current] : undefined;
        const at = ids && was !== undefined ? ids.indexOf(was) : -1;
        choicePopup.current = at >= 0 ? at : Math.max(0, Math.min(choicePopup.current, choiceLive.length - 1));
        choicePopup.values = choiceLive;
        choiceIds = ids;
    }

    function activateOption(o: var): void {
        if (SettingsModel.opensPopup(o) && !SettingsModel.isDimmed(catId, o.id))
            openChoice();
        else if (SettingsModel.activate(catId, o.id)) {
            // Something opened outside the shell (a terminal): close the menu, as APPS does.
            leaving();
            closeRequested();
        }
    }

    // "" on success, else why not.
    function openChoice(): string {
        const o = column === "options" ? opt : null;
        const row = o ? options.rowAt(option) : null;
        if (!o || !row)
            return "error: no option has the focus";
        if (!SettingsModel.opensPopup(o) || SettingsModel.isDimmed(catId, o.id))
            return "error: this option has no choice pop-up";
        const v = SettingsModel.value(catId, o.id);
        const p = row.mapToItem(root, 0, 0);
        choiceMulti = o.type === "multi";
        choiceReadOnly = SettingsModel.opensOf(o) !== null;
        choiceCat = catId;
        choiceOptId = o.id;
        choicePopup.values = SettingsModel.popupValues(o);
        choiceIds = SettingsModel.levelIds(o);
        choicePopup.multi = choiceMulti;
        choicePopup.readOnly = choiceReadOnly;
        choicePopup.marked = choiceMulti ? v : [];
        choicePopup.current = choiceMulti ? (v[0] ?? 0) : choiceReadOnly ? 0 : v;
        choicePopup.anchorX = p.x + row.width;
        choicePopup.anchorY = p.y;
        choicePopup.anchorH = row.height;
        choicePopup.limitTop = listsY - options.railRoom;
        choicePopup.limitBottom = bottomY;
        choiceId = catId + "." + o.id;
        choicePopup.open = true;
        choicePopup.forceActiveFocus();
        Sounds.play("choiceOpen");               // junction: front C's pop-up, front D's sounds
        return "";
    }

    function closeChoice(): void {
        if (choiceId === "")
            return;
        if (choiceMulti)
            SettingsModel.setMarked(choiceCat, choiceOptId, choicePopup.marked);
        choicePopup.open = false;
        choiceId = "";
        actionMenu = false;                      // spec 020
        root.forceActiveFocus();
    }

    // Where the pop-up's plate and the cursor's row are on the screen (tests), or null.
    function choiceGeometry(): var {
        return choiceId === "" ? null : choicePopup.geometry();
    }

    // `pause choice`: open | pick <i> | toggle <i> | close; "ok" or "error: …".
    function choiceCommand(cmd: string, arg: string): string {
        if (cmd === "open") {
            const err = openChoice();
            return err === "" ? "ok" : err;
        }
        if (choiceId === "")
            return "error: no choice pop-up is open";
        const i = parseInt(arg);
        if (cmd === "close") {
            closeChoice();
            return "ok";
        }
        if (cmd !== "pick" && cmd !== "toggle")
            return `error: unknown command ${cmd} (open, pick, toggle or close)`;
        if (choiceReadOnly)
            return "error: this list is only to read";
        if (!Number.isInteger(i) || i < 0 || i >= choicePopup.count)
            return `error: ${arg} is not a value index`;
        if (cmd === "pick" && choiceMulti)
            return "error: a multiple choice marks with toggle";
        if (cmd === "toggle" && !choiceMulti)
            return "error: a single choice picks with pick";
        if (cmd === "pick")
            choicePopup.activate(i);
        else if (!choicePopup.toggle(i))
            return "error: at least one value stays marked";
        return "ok";
    }
    // --- end front C ------------------------------------------------------------------------------------

    function setCategory(i: int): void {
        if (i === category)
            return;
        category = i;
        option = 0;
    }

    function enterOptions(): void {
        if (opts.length === 0)
            return;
        column = "options";
        option = 0;
    }

    // Back to the categories, on category `i` (a reopened pop-up, `settings reset`).
    function restart(i: int): void {
        closeRowPane();                     // spec 021
        choicePopup.open = false;           // spec 013: a reopened menu has no pop-up
        choiceId = "";
        column = "categories";
        category = Math.max(0, Math.min(i, Math.max(0, cats.length - 1)));
        option = 0;
        if (pendingOption !== "") {              // spec 021: shell.openSystemAt(category, row)
            focusOption(pendingOption);
            pendingOption = "";
        }
    }
    // spec 021 (contracts/janelinha.md): the focus on row `id` of the category shown (the card's footer, a click on
    // the weather's dash). False when the category has no such row.
    property string pendingOption: ""
    function focusOption(id: string): bool {
        const i = opts.findIndex(o => o.id === id);
        if (i < 0)
            return false;
        column = "options";
        option = i;
        return true;
    }

    Keys.onPressed: event => {
        const k = event.key;
        const n = opts.length + paneCount;      // spec 020: the list's items after the rows
        event.accepted = true;
        if (askPane) {                           // spec 020: the dialog takes every key while shown
            secretDialog.handleKey(event);
            return;
        }
        if (rowPaneObject) {                     // spec 021: a Top bar pane takes every key while open
            if (!rowPaneObject.handleKey(event) && (k === Qt.Key_Escape || k === Qt.Key_Left)) {
                Sounds.play("back");
                closeRowPane();
            }
            return;
        }
        if (column === "categories") {
            if (k === Qt.Key_Up && cats.length > 0) {
                Sounds.play("move");             // spec 013, front D
                setCategory((category - 1 + cats.length) % cats.length);
            } else if (k === Qt.Key_Down && cats.length > 0) {
                Sounds.play("move");             // spec 013, front D
                setCategory((category + 1) % cats.length);
            } else if (k === Qt.Key_Right || k === Qt.Key_Return || k === Qt.Key_Enter) {
                if (opts.length > 0)
                    Sounds.play("confirm");      // spec 013, front D
                enterOptions();
            }
            else if (k === Qt.Key_Escape)
                closeRequested();
            else
                event.accepted = false;
            return;
        }
        const o = opts[option];
        // spec 020: on a list item, ← and Esc go back, Enter acts (activateItem).
        if (itemIndex >= 0 && (k === Qt.Key_Left || k === Qt.Key_Right || k === Qt.Key_Return || k === Qt.Key_Enter)) {
            if (k === Qt.Key_Left) {
                Sounds.play("back");
                column = "categories";
            } else if (k !== Qt.Key_Right)
                activateItem(itemIndex);
            return;
        }
        if (k === Qt.Key_Up) {
            Sounds.play("move");                 // spec 013, front D
            option = (option - 1 + n) % n;
        } else if (k === Qt.Key_Down) {
            Sounds.play("move");                 // spec 013, front D
            option = (option + 1) % n;
        } else if (k === Qt.Key_Left) {
            if (changes(o))
                SettingsModel.step(catId, o.id, -1);
            else {
                Sounds.play("back");             // spec 013, front D
                column = "categories";
            }
        } else if (k === Qt.Key_Right) {
            if (changes(o))
                SettingsModel.step(catId, o.id, 1);
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter)
            activateOption(o);
        else if (k === Qt.Key_Escape) {
            Sounds.play("back");                 // spec 013, front D
            column = "categories";
        } else
            event.accepted = false;
    }

    // --- mouse -------------------------------------------------------------------------------------
    // Hover moves the focus only when the pointer really moved. Qt re-sends hover to items that
    // appear or move under a resting pointer (the pop-up opening under it, a new category's rows
    // after ↑↓), and that must not take the focus from the keyboard. A hover is noted and
    // settled after the event, once the pointer handler (on top) has said whether it moved.
    property var pendingHover: null              // { column, index }
    property bool pointerMoved: false

    function noteHover(col: string, i: int): void {
        pendingHover = { column: col, index: i };
        Qt.callLater(root.settleHover);
    }

    function settleHover(): void {
        const h = pendingHover;
        const moved = pointerMoved;
        pendingHover = null;
        pointerMoved = false;
        if (!h || !moved)
            return;
        if (h.column !== column || (h.column === "categories" ? h.index !== category : h.index !== option))
            Sounds.play("move");                 // spec 013, front D
        if (h.column === "categories") {
            column = "categories";
            setCategory(h.index);
        } else {
            column = "options";
            option = h.index;
        }
    }

    // --- dump (contracts/ipc.md) -----------------------------------------------------------------
    function rectOf(item: Item, x: real, y: real, w: real, h: real): var {
        if (!item)
            return null;
        const p = item.mapToItem(null, x, y);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(w), h: Math.round(h) };
    }

    function dumpState(): var {
        const row = column === "options" ? (itemIndex >= 0 ? live.rowAt(itemIndex) : options.rowAt(option)) : null;
        const value = row?.valueItem ?? null;
        const catItemY = categoryList.railRoom + category * categoryList.pitch - categoryList.scrollY;
        return {
            focus: column,
            category: catId,
            option: opt ? opt.id : itemIndex >= 0 ? `item:${pane.rows[itemIndex]?.id ?? ""}` : null,
            pane: liveState(),                   // spec 020
            dialog: askPane ? secretDialog.dumpState() : null,
            rowPane: rowPaneObject ? Object.assign({ pane: rowPane }, rowPaneObject.dumpState(), rowPane !== "tray" ? {} : {
                drawn: trayRows.item !== null,
                box: trayRows.item ? rectOf(trayRows, 0, 0, trayRows.width, (trayRows.item as Item).height) : null,
                optionsBox: rectOf(options, 0, 0, options.width, options.height),
                bottom: Math.round(root.mapToItem(null, 0, root.bottomY).y)
            }) : null,   // spec 021
            keys: keys.map(k => `${k.key} ${k.label}`),
            card: { title: card.title, text: card.text, note: card.note, meta: card.meta },
            geometry: {
                s: Math.round(s * 1000) / 1000,
                // spec 014: the columns' scroll, in whole rows (layout: it follows the panel's size)
                scroll: {
                    categories: categoryList.scrollState(),
                    options: { y: Math.round(options.scrollY), overflows: options.overflows }
                },
                panel: rectOf(root, 0, 0, width, height),
                item: row ? rectOf(row, 0, 0, row.width, row.height)
                          : cat ? rectOf(categoryList, categoryList.itemX, catItemY, categoryList.width - categoryList.itemX, options.rowH) : null,
                value: value ? rectOf(value, 0, 0, value.width, value.height) : null,
                // spec 013: the three columns (the middle one is the option rows, past the kite's room)
                columns: {
                    left: rectOf(categoryList, 0, 0, categoryList.width, categoryList.height),
                    middle: rectOf(options, options.selectorRoom, 0, hx(Tokens.space.settingsOptsW), options.height),
                    right: rectOf(card, 0, 0, card.width, card.height)
                }
            }
        };
    }

    // --- what the card and the footer say (FR-014, FR-015) ------------------------------------
    // The catalog marks commands as code spans (`yorha update`); the card has no code style, so they
    // read as plain words, as in every other description (audit D-10).
    function plain(t: string): string {
        return t.split("`").join("");
    }
    readonly property var cardInfo: {
        if (SettingsModel.error !== "")
            return { title: Strings.settings.title, text: "", note: SettingsModel.error, kind: "alert", meta: [] };
        if (!cat)
            return { title: "", text: "", note: "", kind: "alert", meta: [] };
        if (itemIndex >= 0) {                    // spec 020: a list item's card, from its pane
            const c = pane.cardAt(itemIndex) ?? {};
            return { title: c.title ?? "", text: c.text ?? "", note: c.note ?? "", kind: "info", meta: c.meta ?? [] };
        }
        if (!opt)
            return {
                title: cat.label,
                text: plain(cat.about ?? ""),
                note: "",
                kind: "alert",
                meta: [{ label: Strings.settings.count, value: String(opts.length) }]
            };
        const dimmed = SettingsModel.isDimmed(catId, opt.id);
        const busy = SettingsModel.busy === catId + "." + opt.id;
        // spec 019 (FR-005): a value of the system has no DEFAULT, only NOW, after what the provider
        // adds; a provider's note is a refused write or a state to tell (FR-002).
        if (SettingsModel.isSys(opt)) {
            const note = dimmed ? SettingsModel.needsText(catId, opt.id) : SettingsModel.noteOf(opt);
            const shown = SettingsModel.display(catId, opt.id);
            const now = opt.type === "action" || shown === "" ? [] : [{ label: Strings.settings.nowLabel, value: shown }];
            return {
                title: opt.label,
                text: plain(opt.desc ?? ""),
                note: note,
                kind: "alert",
                meta: SettingsModel.metaOf(opt).concat(now)
            };
        }
        return {
            title: opt.label,
            text: plain(opt.desc ?? ""),
            note: dimmed ? SettingsModel.needsText(catId, opt.id) : busy ? String(opt.busy ?? "") : "",
            kind: dimmed ? "alert" : "info",
            meta: opt.type === "multi" ? [{ label: Strings.settings.nowLabel, value: SettingsModel.display(catId, opt.id) }]
                : SettingsModel.hasValue(opt) ? [
                { label: Strings.settings.defaultLabel, value: SettingsModel.defaultDisplay(catId, opt.id) },
                { label: Strings.settings.nowLabel, value: SettingsModel.display(catId, opt.id) }
            ] : []
        };
    }

    // The extra hints go before Esc, as in the pause menu's mockup ("… Tab Next tab, Esc Close").
    // With the password or pairing dialog open its hints are in the dialog only, as the DISPLAYS tab's
    // KeepDialog does (spec 018): the footer stays empty instead of saying the same keys twice.
    readonly property var keys: askPane ? [] : choiceId !== "" ? choiceKeys : listKeys
    // spec 013: the pop-up takes Tab too, so the hints have no "Next tab"
    readonly property var choiceKeys: choiceReadOnly ? [
        { key: Strings.settings.keyUpDown, label: Strings.settings.select },
        { key: Strings.settings.keyEsc, label: Strings.settings.close }
    ] : [
        { key: Strings.settings.keyUpDown, label: Strings.settings.select },
        { key: Strings.settings.keyEnter, label: choiceMulti ? Strings.settings.mark : Strings.settings.choose },
        { key: Strings.settings.keyEsc, label: choiceMulti ? Strings.settings.done : Strings.settings.cancel }
    ]
    readonly property var listKeys: {
        const b = baseKeys, last = b[b.length - 1];
        return last?.key === Strings.settings.keyEsc ? b.slice(0, -1).concat(extraKeys, [last]) : b.concat(extraKeys);
    }
    readonly property var baseKeys: {
        const S = Strings.settings;
        if (!cat)
            return [{ key: S.keyEsc, label: S.close }];
        if (itemIndex >= 0)                      // spec 020: a list item
            return itemActions.length > 0
                ? [{ key: S.keyUpDown, label: S.select }, { key: S.keyEnter, label: itemActions.length === 1 ? itemActions[0].label : Strings.live.actions }, { key: S.keyEsc, label: S.back }]
                : [{ key: S.keyUpDown, label: S.select }, { key: S.keyEsc, label: S.back }];
        if (rowPane === "tray")                  // spec 021: Tray apps open (TrayAppsPane.handleKey)
            return [{ key: S.keyUpDown, label: S.select }, { key: S.keyLeftRight, label: S.change }, { key: S.keyEsc, label: S.back }];
        if (!opt)
            return opts.length > 0
                ? [{ key: S.keyUpDown, label: S.select }, { key: S.keyRight, label: S.open }, { key: S.keyEsc, label: S.close }]
                : [{ key: S.keyUpDown, label: S.select }, { key: S.keyEsc, label: S.close }];
        const out = [{ key: S.keyUpDown, label: S.select }];
        const dimmed = SettingsModel.isDimmed(catId, opt.id);
        if (!dimmed && SettingsModel.hasValue(opt)) {
            out.push({ key: S.keyLeftRight, label: S.change });
            if (opt.setting === "weather.location" && Weather.mode === "auto")      // spec 021 (FR-059)
                out.push({ key: S.keyEnter, label: S.topbar.locateAgain });
        } else if (!dimmed && opt.type === "action")
            out.push({ key: S.keyEnter, label: String(opt.text ?? "") });
        else if (!dimmed && (opt.type === "multi" || opt.type === "pane"))   // spec 021: pane
            out.push({ key: S.keyEnter, label: S.open });
        out.push({ key: S.keyEsc, label: S.back });
        return out;
    }

    // --- layout ----------------------------------------------------------------------------------
    // Lists start at y 170 with their items (the rails go 7 px above); the footer rule sits
    // 88 px above the panel's bottom, and the columns stop 24 px before it.
    readonly property int listsY: u(startY)
    readonly property int optionsX: hx(480)
    readonly property int bottomY: height - u(Tokens.space.popupH - 820) - u(24)

    Label {
        x: categoryList.x + categoryList.itemX
        y: root.u(root.startY - 34)
        s: root.s
        role: "small"
        text: Strings.settings.categories
        color: Tokens.color.mediumGray
    }

    CursorList {
        id: categoryList
        x: root.hx(48)
        y: root.listsY - railRoom
        width: itemX + root.hx(Tokens.space.settingsCatsW)
        height: fitHeight(root.bottomY - y)      // spec 014: whole rows; the rest scrolls
        visible: root.cats.length > 0
        s: root.s
        variant: "opaque"
        // spec 015 (contracts/sinal.md): the Updates row carries NEW with the menu form of the sign.
        model: root.cats.map(c => c.id === "updates" && Updater.signMenu ? { label: c.label, tag: Strings.notify.newTag } : c.label)
        currentIndex: root.category
        focused: root.column === "categories"
        wrap: true
        keysEnabled: false
        onHoveredIndex: index => root.noteHover("categories", index)
        onCursorRequested: index => {            // the wheel left the cursor out of view
            root.column = "categories";
            root.setCategory(index);
        }
        onActivated: index => {
            Sounds.play("confirm");              // spec 013, front D
            root.setCategory(index);
            root.enterOptions();
        }
    }

    // The options column's caption: the category's name and how many settings it has.
    Row {
        x: root.optionsX
        y: root.u(root.startY - 34)
        spacing: root.u(14)
        visible: root.cat !== null

        Label {
            s: root.s
            role: "small"
            upper: true
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            elide: Text.ElideRight
            width: Math.min(implicitWidth, root.hx(Tokens.space.settingsOptsW) - countLabel.implicitWidth - parent.spacing)
            text: root.cat?.label ?? ""
        }
        Label {
            id: countLabel
            s: root.s
            role: "small"
            text: `${root.opts.length} ${Strings.settings.count}`
            color: Tokens.color.mediumGray
        }
    }

    OptionList {
        id: options
        x: root.optionsX - selectorRoom
        y: root.listsY - railRoom
        width: root.hx(Tokens.space.settingsOptsW) + selectorRoom + shadowRoom
        // spec 020: with a pane, only the rows' height; the live list takes the rest. spec 021: with Tray apps open,
        // three rows (the cursor's row stays in view) and the apps' rows take the rest.
        height: root.pane ? Math.min(fitHeight(root.bottomY - y), root.opts.length * pitch - (pitch - rowH) + 2 * railRoom)
              : root.rowPane === "tray" ? Math.min(fitHeight(root.bottomY - y), 3 * pitch - (pitch - rowH) + 2 * railRoom)
              : fitHeight(root.bottomY - y)
        s: root.s
        setKey: root.catId
        options: root.opts
        values: root.values
        dims: root.dims
        currentIndex: Math.min(root.option, Math.max(0, root.opts.length - 1))
        focused: root.column === "options" && root.itemIndex < 0 && root.rowPane !== "tray"   // spec 021: the apps' rows have it
        onHoveredIndex: index => root.noteHover("options", index)
        onCursorRequested: index => {            // the wheel left the cursor out of view
            root.column = "options";
            root.option = index;
        }
        onActivated: index => {
            root.column = "options";
            root.option = index;
            root.activateOption(root.opts[index]);
        }
        onStepped: (index, dir) => {
            root.column = "options";
            root.option = index;
            SettingsModel.step(root.catId, root.opts[index].id, dir);
        }
        onPicked: (index, value) => {
            root.column = "options";
            root.option = index;
            SettingsModel.pick(root.catId, root.opts[index].id, value);
        }
    }

    // spec 020: the pane's live list, under the rows, down to the footer's room
    LiveList {
        id: live
        x: options.x
        y: options.y + options.height + root.u(18)
        width: options.width
        height: fitHeight(root.bottomY - y)
        visible: root.pane !== null
        s: root.s
        caption: root.pane?.caption ?? ""
        setKey: root.cat?.pane ?? ""
        rows: root.pane?.rows ?? []
        busy: root.pane?.busy ?? false
        emptyText: root.pane?.emptyText ?? ""
        currentIndex: root.itemIndex
        focused: root.itemIndex >= 0
        onHoveredIndex: index => root.noteHover("options", root.opts.length + index)
        onCursorRequested: index => {
            root.column = "options";
            root.option = root.opts.length + index;
        }
        onActivated: index => {
            root.column = "options";
            root.option = root.opts.length + index;
            root.activateItem(index);
        }
    }

    // spec 021 (front C's TrayAppsPane): SYSTEM › Top bar › Tray apps, the apps' rows under the page's rows while open
    Loader {
        id: trayRows
        x: options.x
        y: options.y + options.height + root.u(18)
        width: options.width
        active: root.rowPane === "tray"
        sourceComponent: root.trayAppsPane.view
        onLoaded: {
            const rows = item as TrayAppRows;
            if (!rows)
                return;
            rows.width = Qt.binding(() => trayRows.width);
            rows.s = Qt.binding(() => root.s);
            rows.maxBody = Qt.binding(() => root.bottomY - trayRows.y);
        }
    }

    DescriptionCard {
        id: card
        x: root.hx(1124)
        y: root.listsY
        width: root.hx(Tokens.space.settingsCardW)
        s: root.s
        minHeight: root.u(360)
        maxHeight: root.bottomY - y
        title: root.cardInfo.title
        text: root.cardInfo.text
        note: root.cardInfo.note
        noteKind: root.cardInfo.kind
        meta: root.cardInfo.meta
    }

    // spec 013, front C: the choice pop-up, over the whole page (and so the menu's panel)
    ChoicePopup {
        id: choicePopup
        anchors.fill: parent
        s: root.s
        onPicked: index => {
            Sounds.play("choicePick");           // junction: front D's sounds on front C's pop-up
            if (root.actionMenu) {               // spec 020: a list item's action
                const act = root.menuActions[index];
                const at = root.itemIndex;
                root.closeChoice();
                if (act && at >= 0)
                    root.pane.run(at, act.id);
                return;
            }
            SettingsModel.set(root.choiceCat, root.choiceOptId, index);
            root.closeChoice();
        }
        onToggled: Sounds.play("choicePick")
        onCurrentChanged: if (open) Sounds.play("move")
        onDismissed: {
            Sounds.play("back");
            root.closeChoice();
        }
    }

    // spec 020: a secret or a pairing code asked on screen, over the whole page
    SecretDialog {
        id: secretDialog
        anchors.fill: parent
        s: root.s
        shown: root.askPane !== null
        mode: root.askPane?.ask?.mode ?? "secret"
        title: root.askPane?.ask?.title ?? ""
        text: root.askPane?.ask?.text ?? ""
        note: root.askPane?.ask?.note ?? ""
        onSubmitted: secret => root.askPane?.answer(true, secret)
        onConfirmed: root.askPane?.answer(true, "")
        onCancelled: root.askPane?.answer(false, "")
        onShownChanged: if (!shown && root.visible) root.forceActiveFocus()
    }

    // The pointer's moves, seen by the page itself (an item on top would take the rows' hover).
    // Passive: the rows still get their hover; settleHover runs after both have seen the event.
    HoverHandler {
        id: pointer
        property point last: Qt.point(NaN, NaN)
        onPointChanged: {
            const p = point.scenePosition;
            if (p.x === last.x && p.y === last.y)
                return;
            const first = isNaN(last.x);
            last = p;
            if (first)
                return;
            root.pointerMoved = true;
            Qt.callLater(root.settleHover);
        }
    }
}
