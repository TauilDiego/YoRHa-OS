pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../ds"
import "../ds/primitives"
import "../services"
import "../strings"

// spec 021 (FR-009 to FR-013, US6): the status icons in the corner, in this order: the keyboard layout (only with more
// than one), network, Bluetooth, sound and battery (with its number, "87" or "87+" charging), from BarStatus.icons. A
// fixed Repeater over BarStatus.order (the key is the kind): an icon that doesn't exist is not drawn and takes no room,
// and a change of state never recreates the icons (the pointer keeps its hover).
//   hover: the resting plate behind (like a tab under the pointer); open (its popup, spec 023): the ink plate with the
//   glyph light and the stem down to the rule, 160 ms down and 120 up (FR-013).
//   click: the icon's popup when spec 023 registered it, else its SYSTEM category; the layout always opens SYSTEM ›
//   Keyboard and is not in the Tab ring (P3). On sound: the wheel steps the volume (BarStatus.wheelStep, one per notch
//   of 120, a touchpad's small deltas add up to a notch; the 008 OSD shows it, P2) and the right click mutes.
//   tooltip: after 500 ms still, the state in words, read from BarStatus when it opens, in a window that exists only
//   while shown; it goes when a popup opens (FR-012, FR-073).
Row {
    id: root

    property var hud: null
    readonly property real s: hud?.s ?? 1
    spacing: Tokens.px(Tokens.space.barIconGap, s)

    // for `hud dump`: an icon's box in window coordinates, or null
    function boxOfIcon(kind: string): var {
        for (let i = 0; i < icons.count; i++) {
            const it = icons.itemAt(i) as StatusIcon;
            if (it && it.kind === kind && it.visible) {
                const p = it.mapToItem(null, 0, 0);
                return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(it.width), h: Math.round(it.height) };
            }
        }
        return null;
    }
    // the texts drawn (the layout's code, the battery's number), role "status", for the contrast tests
    function texts(textBox: var): var {
        const out = [];
        for (let i = 0; i < icons.count; i++) {
            const it = icons.itemAt(i) as StatusIcon;
            if (it && it.visible && it.textLabel.visible && it.textLabel.text !== "")
                out.push(textBox("status", it.textLabel));
        }
        return out;
    }

    Repeater {
        id: icons
        model: BarStatus.order
        StatusIcon {
            required property string modelData
            kind: modelData
            hud: root.hud
            anchors.verticalCenter: parent?.verticalCenter
        }
    }

    component StatusIcon: Item {
        id: icon

        property var hud: null
        property string kind: ""
        readonly property var entry: BarStatus.icons.find(i => i.kind === kind) ?? null
        readonly property real s: hud?.s ?? 1
        readonly property real dpr: hud?.dpr ?? 1
        readonly property bool open: Popups.kind !== "" && Popups.trigger === "status:" + kind
        readonly property bool hovered: mouse.containsMouse
        readonly property color fg: open ? hudInk("selInk") : entry?.stale ? hudInk("ink2") : hudInk("ink")
        readonly property Label textLabel: kind === "layout" ? layoutText : batteryText
        readonly property int pad: Tokens.px(3, s)
        function hudInk(role: string): color {
            return hud ? hud.ink(role) : "transparent";
        }

        visible: entry !== null
        implicitWidth: kind === "layout" ? layoutText.implicitWidth
                     : glyph.width + (kind === "battery" ? Tokens.px(5, s) + batteryText.width : 0)
        implicitHeight: hud?.bandH ?? 0

        // the plate: resting under the pointer, ink when its popup is open; with the stem down to the rule
        Rectangle {
            x: -icon.pad
            width: icon.width + 2 * icon.pad
            height: icon.height
            color: icon.open ? icon.hudInk("sel") : icon.hudInk("rest")
            visible: icon.open || icon.hovered
        }
        Rectangle {
            x: -icon.pad
            y: icon.height
            width: icon.width + 2 * icon.pad
            height: icon.open ? Math.max(0, (icon.hud?.ruleY ?? icon.height) - icon.height) : 0
            color: icon.hudInk("sel")
            visible: height > 0
            Behavior on height {
                NumberAnimation {
                    duration: icon.open ? Tokens.motion.popupStemIn : Tokens.motion.popupStemOut
                    easing.type: Easing.OutCubic
                }
            }
        }
        // High contrast: the paper plate behind (as behind the bar's texts), when no other plate is there
        Rectangle {
            x: -3
            y: (icon.height - glyph.height) / 2 - 2
            width: icon.width + 6
            height: glyph.height + 4
            visible: (icon.hud?.plated ?? false) && !icon.open && !icon.hovered
            color: icon.hud?.plate ?? "transparent"
        }

        StatusGlyph {
            id: glyph
            visible: icon.kind !== "layout"
            anchors.verticalCenter: parent.verticalCenter
            kind: icon.kind
            glyphState: icon.entry?.state ?? ""
            level: icon.entry?.level ?? -1
            s: icon.s
            dpr: icon.dpr
            ink: icon.fg
            alert: icon.hudInk("alert")
            // how far this glyph's origin is from the physical pixel grid (the Row's and the bar's positions)
            readonly property point origin: {
                void icon.x; void icon.y; void icon.parent?.x; void icon.parent?.width; void y; void icon.hud?.width;
                return mapToItem(null, 0, 0);
            }
            phaseX: origin.x - Math.floor(origin.x * dpr) / dpr
            phaseY: origin.y - Math.floor(origin.y * dpr) / dpr
        }
        // the layout's code (US) or the battery's number (87, 87+ charging), in tabular figures
        Label {
            id: layoutText
            visible: icon.kind === "layout"
            anchors.verticalCenter: parent.verticalCenter
            s: icon.s
            tone: icon.hud?.tone ?? 0
            role: "small"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            color: icon.fg
            text: icon.kind === "layout" ? String(icon.entry?.state ?? "") : ""
        }
        Label {
            id: batteryText
            visible: icon.kind === "battery"
            x: glyph.width + Tokens.px(5, icon.s)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.ceil(widest.implicitWidth)
            s: icon.s
            tone: icon.hud?.tone ?? 0
            role: "small"
            font.features: ({ "tnum": 1 })
            color: icon.entry?.state === "low" && !icon.open ? icon.hudInk("alert") : icon.fg
            text: icon.kind === "battery" && icon.entry ? `${icon.entry.value}${icon.entry.state === "charging" ? Strings.bar.charging : ""}` : ""
            Label {
                id: widest
                visible: false
                s: icon.s
                role: "small"
                font.features: ({ "tnum": 1 })
                text: "100"            // "100+" may pass it, into the margin: nothing moves (FR-009)
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            anchors.leftMargin: -icon.pad
            anchors.rightMargin: -icon.pad
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            property real wheelSum: 0
            onContainsMouseChanged: {
                if (containsMouse) {
                    tipTimer.restart();
                    // Open on: Hover (FR-018): only an icon whose popup exists (spec 023 registers them)
                    const e = icon.entry;
                    if (e && e.popup !== "" && Popups.avail(e.popup)) {
                        const p = icon.mapToItem(null, 0, 0);
                        Popups.hoverEnter(e.popup, "status:" + icon.kind, icon.hud?.monitorName ?? "", { x: Math.round(p.x), w: Math.round(icon.width) });
                    }
                } else {
                    tipTimer.stop();
                    tip.active = false;
                    Popups.hoverLeave();
                }
            }
            onPressed: {
                tipTimer.stop();
                tip.active = false;
            }
            onClicked: ev => {
                if (ev.button === Qt.RightButton) {
                    if (icon.kind === "sound")
                        BarStatus.toggleMute();
                    return;
                }
                const e = icon.entry;
                if (!e)
                    return;
                if (e.popup !== "") {
                    const p = icon.mapToItem(null, 0, 0);
                    Popups.toggle(e.popup, "status:" + icon.kind, icon.hud?.monitorName ?? "", { x: Math.round(p.x), w: Math.round(icon.width) });
                } else
                    Popups.openSystem({ category: e.category, row: "" });
            }
            // the wheel only on sound: one step per notch (120), a touchpad's small deltas add up to one
            onWheel: ev => {
                if (icon.kind !== "sound") {
                    ev.accepted = false;
                    return;
                }
                wheelSum += ev.angleDelta.y;
                while (wheelSum >= 120) {
                    wheelSum -= 120;
                    BarStatus.volumeStep(1);
                }
                while (wheelSum <= -120) {
                    wheelSum += 120;
                    BarStatus.volumeStep(-1);
                }
            }
        }
        Timer {
            id: tipTimer
            interval: 500
            onTriggered: tip.active = mouse.containsMouse && Popups.kind === ""
        }
        Connections {
            target: Popups
            function onKindChanged(): void {
                if (Popups.kind !== "")
                    tip.active = false;
            }
        }

        // the tooltip: a small ink plate under the bar, centered on the icon (exists only while shown)
        LazyLoader {
            id: tip
            active: false
            PopupWindow {
                id: tipWin
                readonly property string text: BarStatus.tooltip(icon.kind)
                readonly property point at: icon.mapToItem(null, 0, 0)
                anchor.window: icon.hud
                anchor.rect.x: at.x
                anchor.rect.y: icon.hud?.height ?? 0
                anchor.rect.width: icon.width
                anchor.rect.height: Tokens.px(Tokens.space.popupGapBelow, icon.s)
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
                anchor.adjustment: PopupAdjustment.Slide
                implicitWidth: tipText.implicitWidth + 2 * Tokens.px(14, icon.s)
                implicitHeight: tipText.implicitHeight + 2 * Tokens.px(8, icon.s)
                color: "transparent"
                visible: true
                Rectangle {
                    anchors.fill: parent
                    color: Tokens.color.darkGray
                    Label {
                        id: tipText
                        anchors.centerIn: parent
                        s: icon.s
                        role: "small"
                        color: Tokens.color.lightYellow
                        text: tipWin.text
                    }
                }
            }
        }
    }
}
