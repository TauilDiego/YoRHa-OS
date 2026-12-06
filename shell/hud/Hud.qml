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
// FRONT 0 SKELETON: the blocks hold what the bar had (readings, LOG, the clock on the right) until front A.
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

    signal logRequested()                        // spec 008: a click on the unread counter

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
    // growing when only a sliver of gap is left, or when they and the readings fill the screen's width.
    readonly property real barS: tabH / Tokens.space.tabH   // s at 100%
    readonly property real heightS: Math.min(barS * Settings.uiScale,
                                             (Settings.barHeight - fullRule.implicitHeight - 2) / Tokens.space.tabH)
    readonly property real s: heightS * widthFit
    // The width follows `s`, so this is no binding: the fit only ever shrinks, until it all fits, and
    // starts over only when what the bar holds changes. (Measuring and setting both ways never settles.)
    property real widthFit: 1
    readonly property string fitKey: [heightS, tabs.length, modelData?.width ?? 0, readings.map(r => r.available).join(),
                                      right.updateTag.visible, right.logCounter.visible].join("|")
    onFitKeyChanged: {
        widthFit = 1;
        fitTimer.restart();
    }
    function shrinkToFit(): void {
        const room = modelData?.width ?? 0;      // the screen's: a hidden bar's window has no width
        const need = left.tabBar.implicitWidth + right.status.implicitWidth + 2 * margin + 2 * left.title.gap;
        if (room > 0 && need > room) {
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
    readonly property real bandH: left.tabBar.bandH
    readonly property real dpr: Tokens.scaleOf(monitorName)

    // --- data ---------------------------------------------------------------------------------
    readonly property string monitorName: modelData?.name ?? ""
    readonly property var workspaces: Compositor.workspacesFor(monitorName)

    // Tab states as the compositor sees them: selected (focused), normal (exists), dimmed.
    readonly property var tabs: workspaces.map(w => ({
        label: String(w.id).padStart(2, "0"),
        state: w.focused ? "selected" : w.exists ? "normal" : "dimmed"
    }))

    readonly property var readings: [Telemetry.cpu, Telemetry.mem, Audio.vol, Battery.bat]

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
            readings: readings.map(r => ({
                key: r.key,
                label: r.label,
                value: Math.round(r.value * 100),
                critical: r.critical,
                extra: r.extra,
                available: r.available
            })),
            date: Clock.dateText,
            time: Clock.timeText,
            // spec 004 US6 (contracts/ipc.md of spec 004): the tone, and every text's box and
            // color, so the contrast can be measured on the pixels.
            tone: tone >= 0.5 ? "light" : "paper",
            toneMix: Math.round(tone * 1000) / 1000,
            contrast: Settings.barContrast,
            texts: textBoxes(),
            // spec 008 (contracts/ipc.md): the unread counter before the clock
            log: {
                visible: right.logCounter.visible,
                text: right.logCounter.visible ? `${right.logCounter.labelText.text} ${right.logCounter.valueText.text}` : "",
                box: right.logCounter.visible ? boxOf(right.logCounter) : null
            },
            // spec 015 (contracts/sinal.md): the update sign before the LOG counter
            update: {
                visible: right.updateTag.visible,
                text: right.updateTag.visible ? `${right.updateTag.labelText.text} ${right.updateTag.valueText.text}` : "",
                box: right.updateTag.visible ? boxOf(right.updateTag) : null
            },
            // spec 021 (contracts/ipc-dump-e-fixtures.md): the three blocks, the status icons, the tags, the tray, the
            // weather and the popup open. Front 0: the boxes of what exists; the slots fill as the fronts land.
            layout: {
                left: boxOf(left.tabBar),
                center: boxOf(center),
                right: boxOf(right.status),
                titleShown: left.title.visible && left.title.text !== "",
                widthFit: Math.round(widthFit * 1000) / 1000
            },
            status: BarStatus.icons.map(i => ({ kind: i.kind, state: i.state, level: i.level, value: i.value, stale: i.stale,
                                                 box: right.icons.boxOfIcon ? right.icons.boxOfIcon(i.kind) : null })),
            tags: BarStatus.tags,
            tray: Object.assign({ arrow: right.tray.arrowBox ? right.tray.arrowBox() : null, attentionMark: Tray.attention,
                                  drawerShown: right.tray.shownIds ? right.tray.shownIds() : [] }, Tray.dump(),
                                { items: Tray.items.map(i => ({ id: i.id, title: i.title, status: i.status, place: i.place,
                                                                drawn: Tray.iconsInk ? "ink" : "color",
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
        const dx = label.horizontalAlignment === Text.AlignHCenter ? (label.width - label.paintedWidth) / 2 : 0;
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
        for (let i = 0; i < right.readingViews.count; i++) {
            const v = right.readingViews.itemAt(i);
            if (!v || !v.visible)
                continue;
            out.push(textBox("label", v.labelText), textBox("value", v.valueText));
        }
        if (right.updateTag.visible)
            out.push(textBox("update", right.updateTag.labelText), textBox("update", right.updateTag.valueText));
        if (right.logCounter.visible)
            out.push(textBox("log", right.logCounter.labelText), textBox("log", right.logCounter.valueText));
        out.push(textBox("date", right.dateText), textBox("time", right.timeText));
        // spec 021: the weather's, the status icons' and the tags' texts join here (roles weather, status, tag) as the
        // fronts draw them (each block's `texts()`, when it has one)
        for (const b of [center.weather, right.icons, right.tray])
            if (b && typeof b.texts === "function")
                out.push(...b.texts(root.textBox));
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
        rightEdge: right.status.x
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
        onLogRequested: root.logRequested()
    }
}
