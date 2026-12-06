pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../ds/composites"
import "../services"

// spec 021 (FR-001, FR-004): the bar's left block, the workspace tabs (with the brand strips and the dotted rule along
// the bottom) and the active window's title.
// FRONT 0 SKELETON: the pieces moved out of Hud.qml as they were (the title still centered between the tabs and the right
// block). Front A aligns the title left, shrinks it before the center block's gap and adds Window title Off.
Item {
    id: left

    property var hud: null                       // the Hud: s, tone, high, ink(), margins, tabs…
    property real rightEdge: width               // where the right block starts (the title stops a gap before)
    readonly property alias tabBar: tabBar
    readonly property alias title: title
    readonly property alias band: band

    // Tabs + strips + the dotted rule, sitting on the bar's bottom edge.
    TabBar {
        id: tabBar
        x: left.hud.margin
        y: left.hud.height - implicitHeight
        width: left.hud.width - 2 * left.hud.margin
        s: left.hud.s
        tone: left.hud.tone
        high: left.hud.high
        ruleGap: left.hud.ruleGap
        ruleScale: left.hud.ruleScale
        onImplicitWidthChanged: left.hud.refit()
        model: left.hud.tabs.map((t, i) => ({
            label: t.label,
            state: i === tabBar.hoveredIndex && t.state !== "selected" ? "hovered" : t.state
        }))
        onActivated: index => {
            const ws = left.hud.workspaces[index];
            if (ws)
                Compositor.focus(ws.id);
        }
    }

    // The band the tabs sit on: everything else centers vertically on it.
    Item {
        id: band
        y: tabBar.y
        width: left.width
        height: tabBar.bandH

        // Active window title: centered on the bar, shrinking (elided) between the tabs and the right block.
        Label {
            id: title
            readonly property int gap: Tokens.px(26, left.hud.s)
            readonly property real leftEdge: tabBar.x + tabBar.implicitWidth + gap
            readonly property real rightEdge: left.rightEdge - gap
            readonly property real half: Math.max(0, Math.min(left.hud.width / 2 - leftEdge, rightEdge - left.hud.width / 2))
            x: Math.round(left.hud.width / 2 - half)
            width: Math.round(2 * half)
            anchors.verticalCenter: parent.verticalCenter
            s: left.hud.s
            tone: left.hud.tone
            role: "small"
            color: left.hud.ink("ink2")
            text: Compositor.activeTitle
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            visible: width > 0
            HudPlate {
                hud: left.hud
                x: (title.width - title.paintedWidth) / 2 - padX
                width: title.paintedWidth + 2 * padX
                visible: left.hud.plated && title.text !== ""
            }
        }
    }
}
