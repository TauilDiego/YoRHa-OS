pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../services"
import "../strings"

// spec 021 (FR-001, FR-005, FR-015): the bar's right block, anchored right: UPDATE (only with a newer version), the tray
// (the drawer's arrow and the pinned icons; the drawer opens between them and UPDATE), the AWAKE/NIGHT tags and, in the
// corner, the status icons. A gap (barBlockGap) between the pieces.
// The tray may grow (drawer open) only up to a gap after the center block (`leftLimit`): `trayRoom` is the width it can
// take then, for front C's drawer to show only the icons that fit (FR-005, FR-040). `closedWidth` is the block's width
// with the drawer closed, the one the bar's widthFit counts (opening the drawer never shrinks the bar).
Item {
    id: rightBlock

    property var hud: null
    property real leftLimit: 0                   // the center block's right edge
    readonly property alias status: row
    readonly property alias updateTag: updateSign
    readonly property alias tray: trayArea
    readonly property alias tags: tagsRow
    readonly property alias icons: statusIcons
    readonly property int gap: Tokens.px(Tokens.space.barBlockGap, hud?.s ?? 1)

    // the pieces other than the tray, with the gaps the Row puts between them and the tray
    readonly property real othersWidth: (updateSign.visible ? updateSign.width + gap : 0)
                                        + (tagsRow.visible ? tagsRow.width + gap : 0)
                                        + (statusIcons.visible ? statusIcons.width : 0)
                                        + (trayArea.visible && (tagsRow.visible || statusIcons.visible) ? gap : 0)
    readonly property real trayRoom: Math.max(0, Math.floor(width - (hud?.margin ?? 0) - (leftLimit + gap) - othersWidth))
    // The tray's width with the drawer closed: front C's `closedWidth` when it has one, else its width while closed.
    readonly property real trayClosedWidth: {
        const c = trayArea["closedWidth"];
        return typeof c === "number" ? c : trayArea.visible ? trayArea.width : 0;
    }
    readonly property real closedWidth: row.implicitWidth - (trayArea.visible ? trayArea.width - trayClosedWidth : 0)

    // The status texts for `hud dump` (roles "tag", and the status icons' own)
    function texts(textBox: var): var {
        const out = [];
        for (let i = 0; i < tagRepeater.count; i++) {
            const t = tagRepeater.itemAt(i) as StateTag;
            if (t && t.visible)
                out.push(textBox("tag", t.labelText));
        }
        return out.concat(statusIcons.texts(textBox));
    }
    function boxOf(item: Item): var {
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }

    Row {
        id: row
        anchors.right: parent.right
        anchors.rightMargin: rightBlock.hud.margin
        anchors.verticalCenter: parent.verticalCenter
        spacing: rightBlock.gap

        // spec 015: ■ UPDATE <version> (contracts/sinal.md), the forms Bar and Bar and menu
        UpdateTag {
            id: updateSign
            anchors.verticalCenter: parent.verticalCenter
            s: rightBlock.hud.s
            tone: rightBlock.hud.tone
            ink: rightBlock.hud.ink("ink")
            shown: Updater.signBar
            version: Updater.latest
            plate: rightBlock.hud.plate
            plated: rightBlock.hud.plated
            onClicked: Updater.showUpdates()
        }

        // slot: tray (front C)
        // the open drawer may take what is left of trayRoom with the drawer closed, minus the gap its last icon
        // keeps before the arrow (FR-005: the center block never moves nor gets covered)
        TrayArea {
            id: trayArea
            hud: rightBlock.hud
            room: Math.max(0, rightBlock.trayRoom - rightBlock.trayClosedWidth - gap)
            anchors.verticalCenter: parent.verticalCenter
        }

        // FR-015: ■ AWAKE (Never sleep) and ■ NIGHT (Night light on now), only when on
        Row {
            id: tagsRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.px(14, rightBlock.hud.s)
            visible: BarStatus.tags.length > 0
            Repeater {
                id: tagRepeater
                model: ["awake", "night"]
                StateTag {
                    required property string modelData
                    anchors.verticalCenter: parent.verticalCenter
                    hud: rightBlock.hud
                    text: modelData === "awake" ? Strings.bar.awake : Strings.bar.night
                    visible: BarStatus.tags.includes(modelData)
                }
            }
        }

        // slot: status (front A)
        StatusIcons { id: statusIcons; hud: rightBlock.hud; anchors.verticalCenter: parent.verticalCenter }
    }

    // A state tag in the update sign's style: a small square and the word, in the bar's ink (and plate in High).
    component StateTag: Item {
        id: tag
        property var hud: null
        property string text: ""
        readonly property Label labelText: tagLabel
        implicitWidth: tagRow.implicitWidth
        implicitHeight: tagRow.implicitHeight

        Rectangle {
            x: -3
            y: -2
            width: tag.width + 6
            height: tag.height + 4
            visible: tag.hud?.plated ?? false
            color: tag.hud?.plate ?? "transparent"
        }
        Row {
            id: tagRow
            spacing: Tokens.px(6, tag.hud?.s ?? 1)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Tokens.px(Tokens.notify.counterSquare, tag.hud?.s ?? 1)
                height: width
                color: tag.hud?.ink("ink") ?? "transparent"
            }
            Label {
                id: tagLabel
                anchors.verticalCenter: parent.verticalCenter
                s: tag.hud?.s ?? 1
                tone: tag.hud?.tone ?? 0
                role: "small"
                text: tag.text
                color: tag.hud?.ink("ink") ?? "transparent"
            }
        }
    }
}
