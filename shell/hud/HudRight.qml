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
    id: right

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
        anchors.rightMargin: right.hud.margin
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.px(26, right.hud.s)
        onImplicitWidthChanged: right.hud.refit()

        Repeater {
            id: readingViews
            model: right.hud.readings.length

            ReadingView {
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                hud: right.hud
                reading: right.hud.readings[index]
            }
        }

        // spec 015: ■ UPDATE <version> (contracts/sinal.md), the forms Bar and Bar and menu
        UpdateTag {
            id: updateTag
            anchors.verticalCenter: parent.verticalCenter
            s: right.hud.s
            tone: right.hud.tone
            ink: right.hud.ink("ink")
            shown: Updater.signBar
            version: Updater.latest
            plate: right.hud.plate
            plated: right.hud.plated
            onClicked: Updater.showUpdates()
        }

        // slot: tray (front C)
        TrayArea { id: trayArea; hud: right.hud; anchors.verticalCenter: parent.verticalCenter }

        // spec 008: LOG 3 / DND 3 (FR-025) (leaves with front A, FR-015)
        LogCounter {
            id: logCounter
            anchors.verticalCenter: parent.verticalCenter
            s: right.hud.s
            tone: right.hud.tone
            ink: right.hud.ink("ink")
            count: NotifyStore.unread
            dnd: NotifyPrefs.dnd
            plate: right.hud.plate
            plated: right.hud.plated
            onClicked: right.logRequested()
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.px(14, right.hud.s)

            Label {
                id: dateText
                anchors.verticalCenter: parent.verticalCenter
                s: right.hud.s
                tone: right.hud.tone
                role: "headerButton"
                color: right.hud.ink("ink2")
                text: Clock.dateText
                HudPlate { hud: right.hud }
            }
            Label {
                id: timeText
                anchors.verticalCenter: parent.verticalCenter
                s: right.hud.s
                tone: right.hud.tone
                role: "headerButton"
                // High contrast: one step heavier (DemiBold → Bold), on the variable axis too.
                readonly property int weight: right.hud.high ? Font.Bold : textStyle.weight
                font.weight: weight
                font.variableAxes: ({ "wght": weight })
                color: right.hud.ink("ink")
                text: Clock.timeText
                HudPlate { hud: right.hud }
            }
        }

        // slot: status (front A)
        StatusIcons { id: statusIcons; hud: right.hud; anchors.verticalCenter: parent.verticalCenter }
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
