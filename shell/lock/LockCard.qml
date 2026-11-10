pragma ComponentBehavior: Bound

import QtQuick
import "../ds"

// A card on the lock screen (the prototype's ".card", the login's card): the hard shadow, the ink bar
// with its square and title, and the body (padding 17.28, rows 13.44 apart). `body` takes the rows.
Item {
    id: root

    property real s: 1
    property string title
    default property alias body: column.data

    function u(v: real): int {
        return Tokens.px(v, root.s);
    }

    implicitHeight: card.height

    Rectangle {
        x: root.u(4.8)
        y: root.u(4.8)
        width: card.width
        height: card.height
        color: Tokens.color.boxShadow
    }
    Rectangle {
        id: card
        width: root.width
        height: bar.height + column.height
        color: Tokens.color.lightYellow

        Rectangle {
            id: bar
            width: parent.width
            height: root.u(48.5)
            color: Tokens.color.darkGray
            Rectangle {
                x: root.u(17.28)
                anchors.verticalCenter: parent.verticalCenter
                width: root.u(13.44)
                height: width
                color: Tokens.color.lightYellow
            }
            LockLabel {
                x: root.u(17.28 + 13.44 + 11.52)
                anchors.verticalCenter: parent.verticalCenter
                s: root.s
                size: 20.16
                spacing: 1.92
                weight: Font.Medium
                color: Tokens.color.lightYellow
                text: root.title
            }
        }
        Column {
            id: column
            y: bar.height
            x: root.u(17.28)
            width: parent.width - 2 * root.u(17.28)
            topPadding: root.u(17.28)
            bottomPadding: root.u(17.28)
            spacing: root.u(13.44)
        }
    }
}
