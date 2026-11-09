import QtQuick
import "../ds"
import "../ds/primitives"
import "../services"

// The lock screen's paper (spec 017 FR-008, the prototype's direction A): the "Menu" scene's paper,
// its arcs and beams (still: the lock doesn't breathe, so two captures match), the vignette, and the
// two dotted rules at y 48 and 1012 in game px. The overlay's triangles turn this same paper in and
// out (FR-005, FR-006), so entering and leaving show no seam.
Item {
    id: root

    property real s: height / 1080

    Rectangle {
        anchors.fill: parent
        color: Tokens.color.darkYellow
    }
    PaperDecor {
        anchors.fill: parent
        s: root.s
    }
    Vignette {
        anchors.fill: parent
        s: root.s
        enabled: Settings.vignette
    }
    Rule {
        y: Tokens.px(48, root.s)
        width: parent.width
        s: root.s
        kind: "dotted"
        color: Qt.rgba(0x4E / 255, 0x4B / 255, 0x42 / 255, Tokens.wallpaper.ruleAlpha)
    }
    Rule {
        y: Tokens.px(1012, root.s)
        width: parent.width
        s: root.s
        kind: "dotted"
        color: Qt.rgba(0x4E / 255, 0x4B / 255, 0x42 / 255, Tokens.wallpaper.ruleAlpha)
    }
}
