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
    id: leftBlock

    property var hud: null                       // the Hud: s, tone, high, ink(), margins, tabs…
    property real rightEdge: width               // where the right block starts (the title stops a gap before)
    readonly property alias tabBar: tabBar
    readonly property alias title: title
    readonly property alias band: band

    // Tabs + strips + the dotted rule, sitting on the bar's bottom edge.
    TabBar {
        id: tabBar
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
            state: i === tabBar.hoveredIndex && t.state !== "selected" ? "hovered" : t.state
        }))
        onActivated: index => {
            const ws = leftBlock.hud.workspaces[index];
            if (ws)
                Compositor.focus(ws.id);
        }
    }

    // The band the tabs sit on: everything else centers vertically on it.
    Item {
        id: band
        y: tabBar.y
        width: leftBlock.width
        height: tabBar.bandH

        // Active window title: centered on the bar, shrinking (elided) between the tabs and the right block.
        Label {
            id: title
            readonly property int gap: Tokens.px(26, leftBlock.hud.s)
            readonly property real leftEdge: tabBar.x + tabBar.implicitWidth + gap
            readonly property real rightEdge: leftBlock.rightEdge - gap
            readonly property real half: Math.max(0, Math.min(leftBlock.hud.width / 2 - leftEdge, rightEdge - leftBlock.hud.width / 2))
            x: Math.round(leftBlock.hud.width / 2 - half)
            width: Math.round(2 * half)
            anchors.verticalCenter: parent.verticalCenter
            s: leftBlock.hud.s
            tone: leftBlock.hud.tone
            role: "small"
            color: leftBlock.hud.ink("ink2")
            text: Compositor.activeTitle
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            visible: width > 0
            HudPlate {
                hud: leftBlock.hud
                x: (title.width - title.paintedWidth) / 2 - padX
                width: title.paintedWidth + 2 * padX
                visible: leftBlock.hud.plated && title.text !== ""
            }
        }
    }
}
