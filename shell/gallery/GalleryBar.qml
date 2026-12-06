pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../hud"

// The gallery's page 8 (spec 021, front A, T068): every state of the bar's status glyphs (FR-010), at the bar's size and
// at three times it, in ink on paper, in the light ink of a selected icon on the ink plate, and in Bar contrast High's
// darker ink. The captions are the data names (kind · state · level), not product text. The bar itself at 1366, 1920,
// 2048 and 2560 is in the lab's screenshots (lab/021/block-layout.sh: layout-<width>), from the real bar.
Rectangle {
    id: root

    property real s: 1
    property real dpr: 1

    // the bar's scale (68 px bar) is 0.7021 of the page's at 1080: the small glyphs are the bar's size
    function u(v: real): int {
        return Tokens.px(v, s);
    }

    color: Tokens.color.darkYellow

    readonly property var glyphStates: [
        { kind: "network", state: "wifi", level: 0 }, { kind: "network", state: "wifi", level: 1 },
        { kind: "network", state: "wifi", level: 2 }, { kind: "network", state: "wifi", level: 3 },
        { kind: "network", state: "wired", level: -1 }, { kind: "network", state: "off", level: -1 },
        { kind: "network", state: "disconnected", level: -1 }, { kind: "network", state: "airplane", level: -1 },
        { kind: "bluetooth", state: "off", level: -1 }, { kind: "bluetooth", state: "on", level: -1 },
        { kind: "bluetooth", state: "connected", level: -1 },
        { kind: "sound", state: "ok", level: 0 }, { kind: "sound", state: "ok", level: 1 },
        { kind: "sound", state: "ok", level: 2 }, { kind: "sound", state: "ok", level: 3 },
        { kind: "sound", state: "muted", level: 0 },
        { kind: "battery", state: "low", level: 1 }, { kind: "battery", state: "discharging", level: 1 },
        { kind: "battery", state: "discharging", level: 2 }, { kind: "battery", state: "discharging", level: 3 },
        { kind: "battery", state: "discharging", level: 4 }, { kind: "battery", state: "charging", level: 3 }
    ]
    // the three inks: plain (paper), open (selected: light ink on the ink plate), High (darker ink, paper plate)
    readonly property var looks: [
        { bg: Tokens.color.darkYellow, ink: Tokens.color.mediumGray },
        { bg: Tokens.color.darkGray, ink: Tokens.color.lightYellow },
        { bg: Tokens.color.lightYellow, ink: Tokens.color.darkGray }
    ]

    Grid {
        x: root.u(Tokens.space.pageMarginH)
        y: root.u(160)
        columns: 5
        columnSpacing: root.u(28)
        rowSpacing: root.u(22)

        Repeater {
            model: root.glyphStates
            Column {
                id: cell
                required property var modelData
                spacing: root.u(6)
                Row {
                    spacing: root.u(10)
                    Repeater {
                        model: root.looks
                        Rectangle {
                            id: swatch
                            required property var modelData
                            width: big.width + small.width + 3 * root.u(8)
                            height: big.height + 2 * root.u(8)
                            color: swatch.modelData.bg
                            StatusGlyph {
                                id: small
                                x: root.u(8)
                                anchors.verticalCenter: parent.verticalCenter
                                kind: cell.modelData.kind
                                glyphState: cell.modelData.state
                                level: cell.modelData.level
                                s: root.s * 0.7021
                                dpr: root.dpr
                                ink: swatch.modelData.ink
                                alert: Tokens.color.alert
                            }
                            StatusGlyph {
                                id: big
                                x: small.x + small.width + root.u(8)
                                y: root.u(8)
                                kind: cell.modelData.kind
                                glyphState: cell.modelData.state
                                level: cell.modelData.level
                                s: root.s * 0.7021 * 3
                                dpr: root.dpr
                                ink: swatch.modelData.ink
                                alert: Tokens.color.alert
                            }
                        }
                    }
                }
                Label {
                    s: root.s
                    role: "small"
                    color: Tokens.color.darkGray
                    text: `${cell.modelData.kind} · ${cell.modelData.state}${cell.modelData.level >= 0 ? " · " + cell.modelData.level : ""}`
                }
            }
        }
    }
}
