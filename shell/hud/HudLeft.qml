pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../ds/composites"
import "../services"

// spec 021 (FR-001, FR-004): the bar's left block, the workspace tabs (with the brand strips and the dotted rule along
// the bottom) and the active window's title, aligned left right after the tabs. The title ends a gap (18 logical px at
// s 0.70) before the center block, shrinks with an ellipsis, and goes when less than that gap is left for it; SYSTEM ›
// Top bar › Window title Off hides it.
Item {
    id: leftBlock

    property var hud: null                       // the Hud: s, tone, high, ink(), margins, tabs…
    property real rightEdge: width               // where the center block starts (the title stops a gap before)
    readonly property alias tabBar: tabRow
    readonly property alias title: titleLabel
    readonly property alias band: bandItem
    // What the block takes, in window coordinates: from the tabs to the title's last letter (for `hud dump`).
    function contentBox(): var {
        const p = tabRow.mapToItem(null, 0, 0);
        const end = titleLabel.visible ? titleLabel.mapToItem(null, 0, 0).x + Math.min(titleLabel.width, titleLabel.paintedWidth)
                                  : p.x + tabRow.implicitWidth;
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(end - p.x), h: Math.round(tabRow.bandH) };
    }

    // Tabs + strips + the dotted rule, sitting on the bar's bottom edge.
    TabBar {
        id: tabRow
        x: leftBlock.hud.margin
        y: leftBlock.hud.height - implicitHeight
        width: leftBlock.hud.width - 2 * leftBlock.hud.margin
        s: leftBlock.hud.s
        tone: leftBlock.hud.tone
        high: leftBlock.hud.high
        ruleGap: leftBlock.hud.ruleGap
        ruleScale: leftBlock.hud.ruleScale
        onImplicitWidthChanged: leftBlock.hud.refit()
        model: leftBlock.hud.tabs.map((t, i) => ({
            label: t.label,
            state: i === tabRow.hoveredIndex && t.state !== "selected" ? "hovered" : t.state
        }))
        onActivated: index => {
            const ws = leftBlock.hud.workspaces[index];
            if (ws)
                Compositor.focus(ws.id);
        }
    }

    // The band the tabs sit on: everything else centers vertically on it.
    Item {
        id: bandItem
        y: tabRow.y
        width: leftBlock.width
        height: tabRow.bandH

        // Active window title: aligned left after the tabs, shrinking (elided) before the center block.
        Label {
            id: titleLabel
            readonly property int gap: Tokens.px(Tokens.space.barBlockGap, leftBlock.hud.s)
            readonly property real room: Math.floor(leftBlock.rightEdge - gap - x)
            readonly property bool wanted: Settings.valueOf("bar.windowTitle") !== false
            x: tabRow.x + tabRow.implicitWidth + gap
            width: Math.max(0, room)
            anchors.verticalCenter: parent.verticalCenter
            s: leftBlock.hud.s
            tone: leftBlock.hud.tone
            role: "small"
            color: leftBlock.hud.ink("ink2")
            text: wanted ? Compositor.activeTitle : ""
            horizontalAlignment: Text.AlignLeft
            elide: Text.ElideRight
            maximumLineCount: 1
            visible: wanted && room >= gap && text !== ""
            HudPlate {
                hud: leftBlock.hud
                visible: leftBlock.hud.plated && titleLabel.text !== ""
            }
        }
    }
}
