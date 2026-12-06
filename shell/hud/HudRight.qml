pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../services"
import "../strings"

// spec 021 (FR-001, FR-005, FR-015): the bar's right block, anchored right: UPDATE (only with a newer version), the tray
// (the drawer's arrow and the pinned icons; the drawer opens between them and UPDATE), the AWAKE/NIGHT tags and, in the
// corner, the status icons.
// FRONT 0 SKELETON: the right Row of today moved out of Hud.qml as it was (readings, UPDATE, LOG, date and time), with
// the two slots, empty. Front A takes out the readings and LOG and moves the clock to the center block.
Item {
    id: rightBlock

    property var hud: null
    readonly property alias status: status
    readonly property alias readingViews: readingViews
    readonly property alias updateTag: updateTag
    readonly property alias logCounter: logCounter
    readonly property alias dateText: dateText
    readonly property alias timeText: timeText
    readonly property alias tray: trayArea
    readonly property alias icons: statusIcons

    signal logRequested()

    Row {
        id: status
        anchors.right: parent.right
        anchors.rightMargin: rightBlock.hud.margin
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.px(26, rightBlock.hud.s)
        onImplicitWidthChanged: rightBlock.hud.refit()

        Repeater {
            id: readingViews
            model: rightBlock.hud.readings.length

            ReadingView {
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                hud: rightBlock.hud
                reading: rightBlock.hud.readings[index]
            }
        }

        // spec 015: ■ UPDATE <version> (contracts/sinal.md), the forms Bar and Bar and menu
        UpdateTag {
            id: updateTag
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
        TrayArea { id: trayArea; hud: rightBlock.hud; anchors.verticalCenter: parent.verticalCenter }

        // spec 008: LOG 3 / DND 3 (FR-025) (leaves with front A, FR-015)
        LogCounter {
            id: logCounter
            anchors.verticalCenter: parent.verticalCenter
            s: rightBlock.hud.s
            tone: rightBlock.hud.tone
            ink: rightBlock.hud.ink("ink")
            count: NotifyStore.unread
            dnd: NotifyPrefs.dnd
            plate: rightBlock.hud.plate
            plated: rightBlock.hud.plated
            onClicked: rightBlock.logRequested()
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.px(14, rightBlock.hud.s)

            Label {
                id: dateText
                anchors.verticalCenter: parent.verticalCenter
                s: rightBlock.hud.s
                tone: rightBlock.hud.tone
                role: "headerButton"
                color: rightBlock.hud.ink("ink2")
                text: Clock.dateText
                HudPlate { hud: rightBlock.hud }
            }
            Label {
                id: timeText
                anchors.verticalCenter: parent.verticalCenter
                s: rightBlock.hud.s
                tone: rightBlock.hud.tone
                role: "headerButton"
                // High contrast: one step heavier (DemiBold → Bold), on the variable axis too.
                readonly property int weight: rightBlock.hud.high ? Font.Bold : textStyle.weight
                font.weight: weight
                font.variableAxes: ({ "wght": weight })
                color: rightBlock.hud.ink("ink")
                text: Clock.timeText
                HudPlate { hud: rightBlock.hud }
            }
        }

        // slot: status (front A)
        StatusIcons { id: statusIcons; hud: rightBlock.hud; anchors.verticalCenter: parent.verticalCenter }
    }

    // One reading: label, meter, integer percent (+ charging / muted marks). (Leaves with front A, FR-008.)
    component ReadingView: Row {
        id: view
        property var hud: null                   // inline components do not see the file's ids
        property var reading: ({})
        readonly property bool muted: reading.extra === "muted"
        readonly property bool charging: reading.extra === "charging"
        readonly property Label labelText: readingLabel      // for `hud dump` (spec 004 US6)
        readonly property Label valueText: readingValue

        visible: reading.available === true
        spacing: Tokens.px(8, (view.hud?.s ?? 1))

        Label {
            id: readingLabel
            anchors.verticalCenter: parent.verticalCenter
            s: (view.hud?.s ?? 1)
            tone: (view.hud?.tone ?? 0)
            role: "small"
            color: (view.hud?.ink("ink") ?? "transparent")
            text: view.reading.label ?? ""
            // One plate for the whole reading (label, meter, value), behind them; it ends with the
            // value's digits, not with the room kept for "100".
            HudPlate {
                hud: view.hud
                y: -readingLabel.y - padY
                width: readingValue.x + readingValue.paintedWidth + 2 * padX
                height: view.height + 2 * padY
            }
        }
        Meter {
            anchors.verticalCenter: parent.verticalCenter
            s: (view.hud?.s ?? 1)
            tone: (view.hud?.tone ?? 0)
            track: (view.hud?.ink("barTrack") ?? "transparent")
            w: 82
            value: view.reading.value ?? 0
            critical: view.reading.critical === true
        }
        Label {
            id: readingValue
            anchors.verticalCenter: parent.verticalCenter
            // Fixed room for "100", so live values never shift their neighbours.
            width: Math.max(implicitWidth, widest.implicitWidth)
            s: (view.hud?.s ?? 1)
            tone: (view.hud?.tone ?? 0)
            role: "small"
            color: (view.hud?.ink(view.reading.critical ? "alert" : "ink2") ?? "transparent")
            text: view.muted ? Strings.muted
                             : Math.round((view.reading.value ?? 0) * 100) + (view.charging ? Strings.charging : "")
            Label {
                id: widest
                visible: false
                s: (view.hud?.s ?? 1)
                role: "small"
                text: "100"
            }
        }
    }
}
