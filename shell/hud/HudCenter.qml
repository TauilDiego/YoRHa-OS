import QtQuick
import "../ds"
import "../services"

// spec 021 (FR-001 to FR-003, data-model "Bloco do centro"): the bar's center block, always at the screen's middle
// (x = snap(width/2 − w/2)), never between its neighbours: the clock (a fixed box, the widest date and time in the font
// and scale) and the weather.
// FRONT 0 SKELETON: only the weather's slot, centered. The clock stays in the right block until front A moves it here.
Item {
    id: center

    property var hud: null
    property real barWidth: 0
    property real dpr: 1
    readonly property alias weather: weatherView
    height: hud ? hud.bandH : 0
    implicitWidth: weatherView.visible ? weatherView.implicitWidth : 0
    width: implicitWidth
    x: Tokens.snap(barWidth / 2 - width / 2, dpr)

    // slot: weather (front D)
    WeatherView { id: weatherView; hud: center.hud; anchors.verticalCenter: parent.verticalCenter }
}
