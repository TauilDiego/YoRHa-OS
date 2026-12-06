pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../hud"
import "../popup/contents"
import "../services"

// The gallery's page 8 (spec 021, front A, T068): every state of the bar's status glyphs (FR-010), at the bar's size and
// at three times it, in ink on paper, in the light ink of a selected icon on the ink plate, and in Bar contrast High's
// darker ink. The captions are the data names (kind · state · level), not product text. The bar itself at 1366, 1920,
// 2048 and 2560 is in the lab's screenshots (lab/021/block-layout.sh: layout-<width>), from the real bar.
// Under the glyphs (T098), the tray with what it holds now (a fixture or the real apps): the drawer closed and open (the
// real TrayArea, held still: it never touches the bar's drawer) and the menu of the first app that has one, as the card
// shows it.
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

    // --- T098: the tray, closed and open, and an app's menu -------------------------------------------------
    // the bar's look for the TrayArea, at the bar's scale, in the plain ink
    QtObject {
        id: barLook
        readonly property real s: root.s * 0.7021
        readonly property string monitorName: ""
        readonly property real tone: 0
        readonly property var contentItem: null
        readonly property real width: 0
        function ink(role: string): color {
            return Tokens.hudColorAt(role, 0, false);
        }
    }
    readonly property string menuItem: Tray.items.find(i => i.live && i.hasMenu)?.id ?? ""

    Row {
        x: root.u(Tokens.space.pageMarginH)
        y: root.u(770)
        spacing: root.u(60)

        Repeater {
            model: [{ caption: "tray · drawer closed", forced: 0 }, { caption: "tray · drawer open", forced: 1 }]
            Column {
                id: trayCell
                required property var modelData
                spacing: root.u(10)
                Rectangle {
                    width: Math.max(root.u(120), trayArea.width + 2 * root.u(16))
                    height: trayArea.height + 2 * root.u(16)
                    color: Tokens.color.darkYellow
                    border.width: Tokens.hair(1, root.dpr)
                    border.color: Tokens.color.mediumGray
                    TrayArea {
                        id: trayArea
                        anchors.right: parent.right
                        anchors.rightMargin: root.u(16)
                        anchors.verticalCenter: parent.verticalCenter
                        enabled: false
                        hud: barLook
                        room: root.u(900)
                        forced: trayCell.modelData.forced
                    }
                }
                Label {
                    s: root.s
                    role: "small"
                    color: Tokens.color.darkGray
                    text: trayCell.modelData.caption
                }
            }
        }
        Column {
            spacing: root.u(10)
            visible: root.menuItem !== ""
            Rectangle {
                width: root.u(460) * 0.7021
                height: Math.min(appMenu.implicitHeight, root.u(220))
                color: Tokens.color.lightYellow
                clip: true
                TrayMenu {
                    id: appMenu
                    forItem: root.menuItem
                    s: root.s * 0.7021
                    maxBody: root.u(220)
                }
            }
            Label {
                s: root.s
                role: "small"
                color: Tokens.color.darkGray
                text: `tray · menu of ${root.menuItem}`
            }
        }
    }
}
