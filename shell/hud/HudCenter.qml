import QtQuick
import "../ds"
import "../ds/primitives"
import "../services"

// spec 021 (FR-001 to FR-003, data-model "Bloco do centro"): the bar's center block, always at the screen's middle
// (x = snap(width/2 − w/2)), never between its neighbours: the clock and the weather.
// The clock keeps today's form and style (yyyy.MM.dd HH:mm:ss, the time heavier in Bar contrast High), each text in a
// box as wide as its widest value in this font and scale ("8888.88.88", "88:88:88", the time measured at the heavier
// weight), so neither the seconds nor the contrast ever move the block: its width changes only with what it holds
// (the weather's slot, which front D keeps at a fixed width for a unit). A click on the clock opens DATE (centered).
Item {
    id: center

    property var hud: null
    property real barWidth: 0
    property real dpr: 1
    readonly property alias weather: weatherView
    readonly property alias dateText: dateLabel
    readonly property alias timeText: timeLabel
    readonly property alias clock: clockItem
    readonly property real s: hud?.s ?? 1
    readonly property int gap: Tokens.px(Tokens.space.barBlockGap, s)

    height: hud ? hud.bandH : 0
    implicitWidth: clockItem.width + (weatherView.visible && weatherView.implicitWidth > 0 ? gap + weatherView.implicitWidth : 0)
    width: implicitWidth
    x: Tokens.snap(barWidth / 2 - width / 2, dpr)

    Item {
        id: clockItem
        readonly property int clockGap: Tokens.px(14, center.s)
        width: dateLabel.width + clockGap + timeLabel.width
        height: parent.height

        Label {
            id: dateLabel
            anchors.verticalCenter: parent.verticalCenter
            width: Math.ceil(widestDate.implicitWidth)
            s: center.s
            tone: center.hud?.tone ?? 0
            role: "headerButton"
            color: center.hud?.ink("ink2") ?? "transparent"
            text: Clock.dateText
            horizontalAlignment: Text.AlignRight
            HudPlate {
                hud: center.hud
                x: dateLabel.width - dateLabel.paintedWidth - padX
            }
        }
        Label {
            id: timeLabel
            x: dateLabel.width + clockItem.clockGap
            anchors.verticalCenter: parent.verticalCenter
            width: Math.ceil(widestTime.implicitWidth)
            s: center.s
            tone: center.hud?.tone ?? 0
            role: "headerButton"
            // High contrast: one step heavier (DemiBold → Bold), on the variable axis too.
            readonly property int weight: center.hud?.high ? Font.Bold : textStyle.weight
            font.weight: weight
            font.variableAxes: ({ "wght": weight })
            color: center.hud?.ink("ink") ?? "transparent"
            text: Clock.timeText
            horizontalAlignment: Text.AlignLeft
            HudPlate { hud: center.hud }
        }
        // the widest values, never shown
        Label {
            id: widestDate
            visible: false
            s: center.s
            role: "headerButton"
            text: "8888.88.88"
        }
        Label {
            id: widestTime
            visible: false
            s: center.s
            role: "headerButton"
            font.weight: Font.Bold
            font.variableAxes: ({ "wght": Font.Bold })
            text: "88:88:88"
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onClicked: Popups.toggle("date", "clock", center.hud?.monitorName ?? "", null)
            // Open on: Hover (FR-018); with Click both calls do nothing
            onContainsMouseChanged: containsMouse ? Popups.hoverEnter("date", "clock", center.hud?.monitorName ?? "", null)
                                                  : Popups.hoverLeave()
        }
    }

    // slot: weather (front D)
    WeatherView { id: weatherView; hud: center.hud; x: clockItem.width + center.gap; anchors.verticalCenter: parent.verticalCenter }
}
