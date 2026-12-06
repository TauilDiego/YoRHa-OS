import QtQuick
import QtQuick.Shapes

// spec 021 (spec "O clima", data-model "Ícone"): the weather's 8 shapes, our own, drawn in the bar's ink (no icon font,
// no game asset): clear-day, clear-night, few-clouds, cloudy, fog, rain, snow, storm; and "stale", the hollow square
// that takes the glyph's place when the value is over 1 h old (FR-053). Drawn on a 24 × 24 grid of game px and scaled
// to `size` (whole physical px, from the parent). One fill path and one stroke path per shape.
Item {
    id: root

    property string icon: "cloudy"
    property color color: "black"
    property int size: 24

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    readonly property real k: size / 24
    // the cloud, low (cloudy, few-clouds' smaller one aside) and raised (rain, snow, storm: room below for what falls)
    readonly property string cloudLow: "M5.5,20 L18,20 A5,5 0 0 0 18.8,10.06 A6.8,6.8 0 0 0 6.2,10.2 A4.9,4.9 0 0 0 5.5,20 Z"
    readonly property string cloudHigh: "M5.5,16 L18,16 A5,5 0 0 0 18.8,6.06 A6.8,6.8 0 0 0 6.2,6.2 A4.9,4.9 0 0 0 5.5,16 Z"
    readonly property var shapes: ({
        "clear-day": {
            fill: "M7,12 A5,5 0 1 0 17,12 A5,5 0 1 0 7,12 Z",
            stroke: "M12,1.5 L12,4.5 M12,19.5 L12,22.5 M1.5,12 L4.5,12 M19.5,12 L22.5,12 "
                  + "M4.6,4.6 L6.7,6.7 M17.3,17.3 L19.4,19.4 M4.6,19.4 L6.7,17.3 M17.3,6.7 L19.4,4.6"
        },
        "clear-night": { fill: "M14,3 A9,9 0 1 0 21,15.5 A7,7 0 0 1 14,3 Z", stroke: "" },
        "few-clouds": {
            fill: "M4.5,8 A3.5,3.5 0 1 0 11.5,8 A3.5,3.5 0 1 0 4.5,8 Z "
                + "M9,20 L18.5,20 A3.8,3.8 0 0 0 19,12.4 A5,5 0 0 0 9.8,12.8 A3.6,3.6 0 0 0 9,20 Z",
            stroke: "M8,1 L8,2.8 M1,8 L2.8,8 M3,3 L4.3,4.3 M13,3 L11.7,4.3 M3,13 L4.3,11.7"
        },
        "cloudy": { fill: cloudLow, stroke: "" },
        "fog": { fill: "", stroke: "M3,7 L21,7 M5,11 L19,11 M3,15 L21,15 M7,19 L17,19" },
        "rain": { fill: cloudHigh, stroke: "M8,18 L6.5,22 M12.5,18 L11,22 M17,18 L15.5,22" },
        "snow": { fill: cloudHigh + " M6,18 L8.5,18 L8.5,20.5 L6,20.5 Z M10.8,20 L13.3,20 L13.3,22.5 L10.8,22.5 Z"
                      + " M15.5,18 L18,18 L18,20.5 L15.5,20.5 Z", stroke: "" },
        "storm": { fill: cloudHigh + " M12.8,14.5 L9,20 L11.9,20 L10.6,23.8 L15.2,17.8 L12.3,17.8 L13.9,14.5 Z", stroke: "" },
        "stale": { fill: "", stroke: "M7,7 L17,7 L17,17 L7,17 Z" }
    })
    readonly property var shape: shapes[icon] ?? shapes["cloudy"]

    Shape {
        width: 24
        height: 24
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: root.k; yScale: root.k }

        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillColor: root.shape.fill !== "" ? root.color : "transparent"
            PathSvg { path: root.shape.fill !== "" ? root.shape.fill : "M0,0" }
        }
        ShapePath {
            strokeWidth: 2
            strokeColor: root.shape.stroke !== "" ? root.color : "transparent"
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.MiterJoin
            PathSvg { path: root.shape.stroke !== "" ? root.shape.stroke : "M0,0" }
        }
    }
}
