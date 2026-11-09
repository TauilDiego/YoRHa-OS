import QtQuick
import "../ds"

// Text on the lock screen in the prototype's sizes (game px, scaled by `s`): the lock screen is the
// login's sibling (spec 011), whose numbers it keeps, so it doesn't use the menus' text roles.
Text {
    property real s: 1
    property real size: 19.2
    property real spacing: 0
    property int weight: Font.Medium
    property bool tabular: false

    color: Tokens.color.darkGray
    font.family: Tokens.bodyFamily
    font.pixelSize: Math.max(1, Tokens.px(size, s))
    font.weight: weight
    // M PLUS 1 ships as a variable font; without the axis Qt renders its default (thin) instance.
    font.variableAxes: ({ "wght": weight })
    font.letterSpacing: spacing * s
    font.features: tabular ? ({ "tnum": 1 }) : ({})
    renderType: Text.NativeRendering
}
