pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../ds/composites"
import "../services"
import "../strings"

// The HUD (FR-009–FR-014): one bar at the top of each monitor, reserving its height.
// spec 021 (front 0): three blocks with separate owners, HudLeft (tabs, title), HudCenter (clock and weather, at the
// screen's middle) and HudRight (UPDATE, tray, tags, status icons); this file only does the room and the dump.
// No readings and no LOG counter on the bar (FR-008, FR-015): volume and battery are status icons.
// spec 004 US6: the bar has no background of its own. The monitor's wallpaper (and its
// transitions) shows under it, and its colors follow that wallpaper: `tone`, 0 paper → 1 light,
// from WallpaperStore.toneMix (set by the monitor's Wallpaper), handed to every piece.
// 004 acabamento: `high` (Settings.barContrast, System Settings › Appearance › Bar contrast):
// over paper, a darker ink for every text, a paper plate behind the texts (fading out toward the
// light tone, where it is not drawn) and a heavier clock.
PanelWindow {
    id: root

    property var modelData                       // the ShellScreen, from Variants
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Settings.barHeight
    exclusiveZone: implicitHeight
    WlrLayershell.namespace: "yorha-shell-hud"
    color: "transparent"

    // Layout, top to bottom: a little room, the tabs, a visible gap, then the dotted rule.
    // The tab takes a fixed share of the bar; s (research R5) scales the game's 47 px tab to it.
    readonly property real tabShare: 0.485             // 33 px of the default 68
    readonly property real ruleShare: 1.0                // the rule's pattern, relative to s: the game's own size
    readonly property real tabH: Math.round(Settings.barHeight * tabShare)
    // spec 019 (FR-034): Interface scale grows the tabs and the texts, inside the height the person
    // chose. Above 100% the rule keeps the bar's own size and the gap over it gives way; the tabs stop
    // growing when only a sliver of gap is left, or when the blocks fill the screen's width (widthFit).
    readonly property real barS: tabH / Tokens.space.tabH   // s at 100%
    readonly property real heightS: Math.min(barS * Settings.uiScale,
                                             (Settings.barHeight - fullRule.implicitHeight - 2) / Tokens.space.tabH)
    readonly property real s: heightS * widthFit
    // The width follows `s`, so this is no binding: the fit only ever shrinks, until it all fits, and
    // starts over only when what the bar holds changes. (Measuring and setting both ways never settles.)
    property real widthFit: 1
    // spec 021 (FR-005, R1): what the bar holds, never a width (the widths follow `s`), and with the drawer closed:
    // opening the drawer never starts the fit over, and the fit counts the tray as closed.
    readonly property string fitKey: [heightS, tabs.length, modelData?.width ?? 0, right.updateTag.visible,
                                      BarStatus.icons.map(i => i.kind).join(), BarStatus.tags.join(), Tray.enabled,
                                      Tray.pinned.length, center.weather.visible, Settings.valueOf("bar.windowTitle")].join("|")
    onFitKeyChanged: {
        widthFit = 1;
        fitTimer.restart();
    }
    // The center block stays at the middle, so each half must hold its side: the margin, the side's width and a gap.
    // Only as a last resort, and the whole bar shrinks (the center still in the middle). The title never counts: it
    // shrinks and goes on its own (FR-004).
    function shrinkToFit(): void {
        const room = modelData?.width ?? 0;      // the screen's: a hidden bar's window has no width
        const side = Math.max(left.tabBar.implicitWidth, right.closedWidth) + margin + gap;
        const need = 2 * side + center.width;
        if (room > 0 && need > room + 0.5) {
            widthFit *= room / need;
            fitTimer.restart();
        }
    }
    function refit(): void {
        fitTimer.restart();
    }
    Timer {
        id: fitTimer
        interval: 50                             // the row has settled
        onTriggered: root.shrinkToFit()
    }
    readonly property real ruleScale: Math.min(s, barS) * ruleShare
    readonly property real ruleGap: Math.min(17, (Settings.barHeight - Tokens.px(Tokens.space.tabH, s) - usedRule.implicitHeight) / s)   // game px between the tabs and the rule
    readonly property int margin: Tokens.px(14, s)
    readonly property int gap: Tokens.px(Tokens.space.barBlockGap, s)     // between the bar's blocks (18 at s 0.70)
    readonly property real bandH: left.tabBar.bandH
    readonly property int ruleY: left.tabBar.ruleY                         // the dotted rule, from the band's top
    // spec 021 (front A, for front C): the room the tray may take with the drawer open (FR-005, FR-040)
    readonly property real trayRoom: right.trayRoom
    readonly property real dpr: Tokens.scaleOf(monitorName)

    // --- data ---------------------------------------------------------------------------------
    readonly property string monitorName: modelData?.name ?? ""
    readonly property var workspaces: Compositor.workspacesFor(monitorName)

    // Tab states as the compositor sees them: selected (focused), normal (exists), dimmed.
    readonly property var tabs: workspaces.map(w => ({
        label: String(w.id).padStart(2, "0"),
        state: w.focused ? "selected" : w.exists ? "normal" : "dimmed"
    }))

    // spec 004 US6: this monitor's tone (0 paper → 1 light).
    readonly property real tone: WallpaperStore.toneMix[monitorName] ?? 0
    readonly property bool high: Settings.barContrast === "high"
    function ink(role: string): color {
        return Tokens.hudColorAt(role, root.tone, root.high);
    }
    // The High plate behind the texts: paper at 55% over paper, gone in the light tone.
    readonly property color plate: Qt.rgba(Tokens.hudHighPlate.r, Tokens.hudHighPlate.g, Tokens.hudHighPlate.b,
                                           Tokens.hudHighPlate.a * Math.max(0, 1 - root.tone))
    readonly property bool plated: root.high && root.tone < 1

    // What the bar shows, for `hud dump` (contracts/ipc.md).
    function dumpEntry(): var {
        return {
            monitor: monitorName,
            height: height,
            tabs: tabs.map((t, i) => Object.assign({ label: t.label, state: t.state }, left.tabBar.tabGeometry(i))),
            title: Compositor.activeTitle,
            date: Clock.dateText,
            time: Clock.timeText,
            // spec 004 US6 (contracts/ipc.md of spec 004): the tone, and every text's box and
            // color, so the contrast can be measured on the pixels.
            tone: tone >= 0.5 ? "light" : "paper",
            toneMix: Math.round(tone * 1000) / 1000,
            contrast: Settings.barContrast,
            texts: textBoxes(),
            // spec 015 (contracts/sinal.md): the update sign, first in the right block
            update: {
                visible: right.updateTag.visible,
                text: right.updateTag.visible ? `${right.updateTag.labelText.text} ${right.updateTag.valueText.text}` : "",
                box: right.updateTag.visible ? boxOf(right.updateTag) : null
            },
            // spec 021 (contracts/ipc-dump-e-fixtures.md): the three blocks, the status icons, the tags, the tray, the
            // weather and the popup open. `layout`: what each block takes (left: tabs to the title's end; right: UPDATE
            // to the last status icon), in window coordinates.
            layout: {
                left: left.contentBox(),
                center: boxOf(center),
                right: boxOf(right.status),
                titleShown: left.title.visible && left.title.text !== "",
                widthFit: Math.round(widthFit * 1000) / 1000
            },
            status: BarStatus.icons.map(i => ({ kind: i.kind, state: i.state, level: i.level, value: i.value, stale: i.stale,
                                                 popup: i.popup, category: i.category, text: i.text, box: right.icons.boxOfIcon(i.kind) })),
            tags: BarStatus.tags,
            tray: Object.assign({ arrow: right.tray.arrowBox ? right.tray.arrowBox() : null, attentionMark: Tray.attention,
                                  drawerShown: right.tray.shownIds ? right.tray.shownIds() : [] }, Tray.dump(),
                                { items: Tray.items.map(i => ({ id: i.id, title: i.title, status: i.status, place: i.place,
                                                                drawn: Tray.drawn[i.id] ?? (Tray.iconsInk ? "ink" : "color"),
                                                                box: right.tray.boxOfItem ? right.tray.boxOfItem(i.id) : null })) }),
            weather: Object.assign(Weather.dump(), { box: center.weather.visible ? boxOf(center.weather) : null }),
            popupOpen: Popups.kind
        };
    }
    function boxOf(item: Item): var {
        if (!item)
            return null;
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }

    // --- spec 004 US6: the texts, for `hud dump` -------------------------------------------------
    function hex(c: color): string {
        const h = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return "#" + h(c.r) + h(c.g) + h(c.b) + h(c.a);
    }
    function textBox(role: string, label: Label): var {
        const p = label.mapToItem(null, 0, 0);
        const dx = label.horizontalAlignment === Text.AlignHCenter ? (label.width - label.paintedWidth) / 2
                 : label.horizontalAlignment === Text.AlignRight ? label.width - label.paintedWidth : 0;
        return {
            role: role,
            text: label.text,
            x: Math.round(p.x + dx),
            y: Math.round(p.y),
            w: Math.round(label.paintedWidth),
            h: Math.round(label.paintedHeight),
            color: hex(label.color),
            plate: root.plated ? hex(root.plate) : ""
        };
    }
    function textBoxes(): var {
        const out = [];
        root.tabs.forEach((t, i) => {
            const g = left.tabBar.tabGeometry(i);
            const inked = t.state === "selected" || i === left.tabBar.hoveredIndex;
            out.push({
                role: "tab",
                text: t.label,
                x: g.x,
                y: Math.round(left.tabBar.y),
                w: g.w,
                h: left.tabBar.bandH,
                color: hex(root.ink(inked ? "selInk" : t.state === "dimmed" ? "ink2" : "ink")),
                plate: hex(root.ink(inked ? "sel" : "rest"))
            });
        });
        if (left.title.visible && left.title.text !== "")
            out.push(textBox("title", left.title));
        out.push(textBox("date", center.dateText), textBox("time", center.timeText));
        if (right.updateTag.visible)
            out.push(textBox("update", right.updateTag.labelText), textBox("update", right.updateTag.valueText));
        // spec 021: the tags' and the status icons' texts (roles tag, status); the weather's and the tray's join here
        // when their fronts give them a `texts()`
        out.push(...right.texts(root.textBox));
        for (const b of [center.weather, right.tray]) {
            const f = b ? b["texts"] : undefined;
            if (typeof f === "function")
                out.push(...f(root.textBox));
        }
        return out;
    }
    // --- end spec 004 US6 --------------------------------------------------------------------------

    // The rule's height, at the bar's own size and as drawn (never shown).
    Rule {
        id: fullRule
        visible: false
        kind: "dotted"
        s: root.barS * root.ruleShare
    }
    Rule {
        id: usedRule
        visible: false
        kind: "dotted"
        s: root.ruleScale
    }

    // --- the three blocks (spec 021, FR-001) --------------------------------------------------------
    HudLeft {
        id: left
        hud: root
        width: root.width
        height: root.height
        rightEdge: center.x
    }
    HudCenter {
        id: center
        hud: root
        y: left.tabBar.y
        barWidth: root.width
        dpr: root.dpr
    }
    HudRight {
        id: right
        hud: root
        y: left.tabBar.y
        width: root.width
        height: left.tabBar.bandH
        leftLimit: center.x + center.width
    }
}
