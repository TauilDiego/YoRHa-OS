import QtQuick
import "../../ds"
import "../../ds/primitives"

// Identify (spec 018, FR-005, US3.10): the screen's number, big, on an ink square, with its port
// under it, the same number as on the map and in the list. The page shows it on the menu's screen
// and OtherScreens on every other one; it goes by itself (the page's timer) or with any key.
Item {
    id: root

    property real s: 1
    property int number: 1
    property string port: ""
    property bool shown: false

    function u(v: real): int {
        return Tokens.px(v, s);
    }

    visible: shown
    width: u(300)
    height: u(300)

    Rectangle {
        x: root.u(8)
        y: root.u(8)
        width: parent.width
        height: parent.height
        color: Qt.rgba(30 / 255, 29 / 255, 25 / 255, 0.35)
    }
    Rectangle {
        anchors.fill: parent
        color: Tokens.color.darkGray
    }
    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.u(16)
        text: String(root.number)
        color: Tokens.color.lightYellow
        font.family: Tokens.type.title
        font.pixelSize: root.u(190)
        font.weight: Font.ExtraBold
        font.variableAxes: ({ "wght": 800 })
        renderType: Text.NativeRendering
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.u(22)
        s: root.s
        role: "small"
        font.pixelSize: root.u(22)
        text: root.port
        color: Tokens.color.lightYellow
    }
}
