pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../services"
import "../strings"

// The Authentication card (spec 017 FR-008, FR-011, FR-012, FR-016; the prototype's ".A .auth"): the
// user's name, the password field with the focus (ink, light squares), and the message line: the ring
// and "Checking…" while PAM checks (the field dims and holds), "Authentication failed." or the lockout's countdown in the
// alert color, or "Caps Lock is on.". It shows Lock's card; the keys reach Lock from the surface.
LockCard {
    id: root

    readonly property string card: Lock.card
    readonly property bool checking: card === "checking"
    readonly property bool blocked: card === "lockedOut"
    readonly property int fieldPad: u(17.28)
    readonly property color ink: Tokens.color.lightYellow

    title: Strings.lock.authentication

    // --- the user ---------------------------------------------------------------------------------
    Rectangle {
        width: parent.width
        height: root.u(46)
        color: Qt.rgba(0x4E / 255, 0x4B / 255, 0x42 / 255, 0.10)
        Rectangle {
            x: root.u(14)
            anchors.verticalCenter: parent.verticalCenter
            width: root.u(13.44)
            height: width
            color: Tokens.color.darkGray
        }
        LockLabel {
            x: root.u(14 + 13.44 + 12)
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            size: 21
            spacing: 1.2
            weight: Font.DemiBold
            text: Lock.userName
        }
        LockLabel {
            anchors.right: parent.right
            anchors.rightMargin: root.u(14)
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            size: 15
            spacing: 1.5
            weight: Font.Medium
            color: Tokens.color.mediumGray
            text: Strings.lock.user
        }
    }

    // --- the password -----------------------------------------------------------------------------
    Rectangle {
        id: field
        width: parent.width
        height: root.u(49.92)
        color: Tokens.color.darkGray
        opacity: root.checking ? 0.62 : 1

        LockLabel {
            x: root.u(24.96)
            anchors.verticalCenter: parent.verticalCenter
            visible: Lock.length === 0 && squares.live === 0
            s: root.s
            size: 18.24
            spacing: 1.92
            weight: Font.Normal
            color: Tokens.color.lightGray
            text: Strings.lock.password
        }
        Item {
            id: win
            x: root.fieldPad
            width: parent.width - 2 * root.fieldPad
            height: parent.height
            clip: true

            PasswordSquares {
                id: squares
                anchors.verticalCenter: parent.verticalCenter
                s: root.s
                count: Lock.length
                color: root.ink
                window: win.width
                caretOn: Lock.typingAllowed
            }
        }
        // past the width: an ellipsis over the oldest squares
        Item {
            width: root.u(61.44)
            height: parent.height
            opacity: squares.over ? 1 : 0
            Behavior on opacity {
                enabled: !Tokens.instant
                NumberAnimation { duration: 120 }
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: field.color }
                    GradientStop { position: 0.55; color: field.color }
                    GradientStop { position: 1; color: Qt.rgba(field.color.r, field.color.g, field.color.b, 0) }
                }
            }
            LockLabel {
                x: root.u(15.36)
                anchors.verticalCenter: parent.verticalCenter
                s: root.s
                size: 20
                weight: Font.Bold
                color: root.ink
                text: "…"
            }
        }
    }

    // --- the message line: the ring while PAM checks, or the message ----------------------------------
    Item {
        width: parent.width
        height: root.u(24.96)

        LoadingRing {
            visible: root.checking
            running: root.checking
            width: parent.height
            height: parent.height
        }
        // while PAM checks: "Checking…" beside the ring (the prototype's `.msg`: the ring, a 10 px gap, the text)
        LockLabel {
            x: root.checking ? parent.height + root.u(10) : 0
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x
            elide: Text.ElideRight
            s: root.s
            size: 18.24
            spacing: 1.536
            weight: Font.Normal
            tabular: root.blocked
            color: Lock.messageIsError ? Tokens.color.alert : Tokens.color.mediumGray
            text: root.checking ? Strings.lock.checking : Lock.message
        }
    }
}
