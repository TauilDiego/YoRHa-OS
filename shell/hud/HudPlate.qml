import QtQuick

// The High plate behind a bar text (its parent): a few px around it, under it (z -1). The padding stays under 4
// logical px, inside the box the tests leave out of the bar's empty area. (spec 021 front 0: out of Hud.qml so the
// three blocks share it.)
Rectangle {
    property var hud: null                       // the Hud (plate, plated)
    readonly property real padX: 3
    readonly property real padY: 2
    x: -padX
    y: -padY
    z: -1
    readonly property var host: parent           // the Label it sits behind
    width: (host?.paintedWidth ?? 0) + 2 * padX
    height: (host?.paintedHeight ?? 0) + 2 * padY
    color: hud?.plate ?? "transparent"
    visible: hud?.plated ?? false
}
