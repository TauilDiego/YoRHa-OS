import QtQuick
import Quickshell
import "../ds"
import "../ds/primitives"
import "../services"
import "../strings"

// The top bar's update sign (spec 015, contracts/sinal.md): a small square, UPDATE and the newer
// version, before the LOG counter, while Updater.signBar (a newer version, with the sign's form Bar or
// Bar and menu). Modelled on LogCounter: the bar's tone through `ink`, and with Bar contrast: High the
// paper plate behind it (`plate`, `plated`). A click opens SYSTEM › Updates.
// spec 021 (FR-062): with the UPDATE card registered (Popups, contents/UpdatePopup), the click toggles the card under
// the sign, on this bar's screen; without it, the click is the old one (clicked(): SYSTEM › Updates). Open on: Hover
// (FR-018) also opens it when the pointer rests on the sign.
Item {
    id: root

    property real s: 1
    property real tone: 0
    property bool shown: false
    property string version: ""
    property color ink: Tokens.hudColor("ink", tone)
    property color plate: "transparent"
    property bool plated: false

    signal clicked()

    readonly property Label labelText: label
    readonly property Label valueText: value

    visible: shown && version !== ""
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Rectangle {
        x: -3
        y: -2
        width: root.width + 6
        height: root.height + 4
        visible: root.plated
        color: root.plate
    }

    Row {
        id: row
        spacing: Tokens.px(6, root.s)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.px(Tokens.notify.counterSquare, root.s)
            height: width
            color: root.ink
        }
        Label {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            tone: root.tone
            role: "small"
            text: Strings.updates.barTag
            color: root.ink
        }
        Label {
            id: value
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            tone: root.tone
            role: "small"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            font.features: ({ "tnum": 1 })
            text: root.version
            color: root.ink
        }
    }

    // The bar's screen, read at the click (not a binding: a binding on the window's screen reads a dangling screen
    // object when an output goes away, a WARN on 0.56). QsWindow.window is typed QObject: through a `var`.
    function screenName(): string {
        return root.nameOf(QsWindow.window);
    }
    function nameOf(w: var): string {
        return w?.screen?.name ?? "";
    }
    function anchorBox(): var {
        const p = root.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), w: Math.round(root.width) };
    }
    readonly property bool card: Popups.avail("update")

    MouseArea {
        anchors.fill: parent
        anchors.margins: -Tokens.px(4, root.s)
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: {
            if (root.card)
                Popups.toggle("update", "update", root.screenName(), root.anchorBox());
            else
                root.clicked();
        }
        onContainsMouseChanged: {
            if (!root.card)
                return;
            if (containsMouse)
                Popups.hoverEnter("update", "update", root.screenName(), root.anchorBox());
            else
                Popups.hoverLeave();
        }
    }
}
