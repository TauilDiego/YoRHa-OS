import QtQuick
import ".."

// The loading ring (the "one loading animation" rule, spec 010 item D; spec 018 FR-019): the cursor
// theme's Loading_Circle frames (NieR Cursors by Beinsezii, MIT, recolored ink on paper; the same
// frames as the login theme's, shell/assets/ring/frames.txt), 90 frames at 60 frames/s, `size` game px
// × s. It only turns while `running` and shown; reduced motion keeps it turning, since a still ring
// would read as a hang (as the login theme's).
Item {
    id: root

    property real s: 1
    property real size: 26
    property bool running: true
    property int frame: 0

    readonly property int frames: 90
    readonly property int frameMs: 17

    implicitWidth: Tokens.px(size, s)
    implicitHeight: Tokens.px(size, s)

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("../../assets/ring/ring-" + (root.frame < 10 ? "0" : "") + root.frame + ".png")
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: false
    }

    NumberAnimation {
        target: root
        property: "frame"
        from: 0
        to: root.frames - 1
        duration: root.frames * root.frameMs
        loops: Animation.Infinite
        running: root.running && root.visible && !Tokens.frozen      // fixtures: still, for equal screenshots
    }
}
