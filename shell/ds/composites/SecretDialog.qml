pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import ".."
import "../base"
import "../primitives"
import "../../lock"
import "../../strings"

// spec 020 (front 0, contracts/ui-components.md): the dialog that asks a secret on screen (a Wi-Fi
// password, a Bluetooth PIN) or a yes/no on a code (a Bluetooth passkey). Over the page, the game's
// ink and a Card, as ConfirmDialog; the secret is typed as the lock screen's squares (PasswordSquares),
// never shown and with no typing sound (owner, 01.11). Tab shows or hides the text.
//   mode: "secret" (typed, submitted with Enter) | "confirm" (Enter yes, Esc no)
//   note: why it is asked again ("Wrong password. Try again."), in alert
// submitted(secret) / confirmed() / cancelled(); the parent sets `shown` and closes it.
// The typed text stays here and is cleared every time the dialog shows.
Item {
    id: root

    readonly property var window: QsWindow.window
    readonly property real dpr: Tokens.scaleOf(window?.screen?.name ?? "")

    property real s: 1
    property bool shown: false
    property string mode: "secret"
    property string title: ""
    property string text: ""
    property string note: ""
    property bool reveal: false
    property string secret: ""
    readonly property int count: secret.length

    signal submitted(string secret)
    signal confirmed()
    signal cancelled()

    visible: shown
    onShownChanged: {
        secret = "";
        reveal = false;
        if (shown)
            forceActiveFocus();
    }
    onNoteChanged: if (note !== "") secret = ""

    function u(v: real): int {
        return Tokens.px(v, root.s);
    }

    readonly property var keys: mode === "confirm" ? [
        { key: Strings.settings.keyEnter, label: Strings.live.confirm },
        { key: Strings.settings.keyEsc, label: Strings.live.cancel }
    ] : [
        { key: "Tab", label: reveal ? Strings.live.hide : Strings.live.show },
        { key: Strings.settings.keyEnter, label: Strings.live.submit },
        { key: Strings.settings.keyEsc, label: Strings.live.cancel }
    ]

    // The test's hand on it (`pause dump`, check-020): no secret, only how many characters.
    function dumpState(): var {
        return { shown: shown, mode: mode, title: title, note: note, count: count, reveal: reveal };
    }
    // Typing from a test (`yorha` IPC): the same path as the keys.
    function type(t: string): void {
        if (mode === "secret")
            secret += t;
    }

    Keys.onPressed: event => handleKey(event)
    // Also called by the page when the keys reach it first (the pause menu gives the page the focus).
    function handleKey(event: var): void {
        const k = event.key;
        event.accepted = true;
        if (k === Qt.Key_Escape)
            cancelled();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (mode === "confirm")
                confirmed();
            else
                submitted(secret);
        } else if (mode !== "secret")
            return;
        else if (k === Qt.Key_Tab)
            reveal = !reveal;
        else if (k === Qt.Key_Backspace)
            secret = secret.slice(0, -1);
        else if (event.text !== "" && event.text.charCodeAt(0) >= 32)
            secret += event.text;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 1 - Tokens.motion.dialogTo)
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.cancelled()
    }

    Item {
        id: box
        width: root.u(Tokens.space.confirmW)
        height: hints.y + hints.height + root.u(24)
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
        Card {
            id: card
            anchors.fill: parent
            s: root.s
            mark: true
            title: root.title
        }
        Label {
            id: body
            x: card.margin
            y: card.headerH + root.u(26)
            width: parent.width - 2 * card.margin
            s: root.s
            role: "standard"
            font.weight: Font.Medium
            font.variableAxes: ({ "wght": Font.Medium })
            wrapMode: Text.Wrap
            text: root.text
        }
        Label {
            id: alert
            x: card.margin
            y: body.y + body.implicitHeight + root.u(14)
            width: parent.width - 2 * card.margin
            visible: root.note !== ""
            s: root.s
            role: "small"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            wrapMode: Text.Wrap
            text: root.note
            color: Tokens.color.alert
        }
        // The field: a plate with the squares (or the text, shown with Tab).
        Rectangle {
            id: field
            visible: root.mode === "secret"
            x: card.margin
            y: (alert.visible ? alert.y + alert.implicitHeight : body.y + body.implicitHeight) + root.u(24)
            width: parent.width - 2 * card.margin
            height: root.u(56)
            color: Tokens.color.darkYellow
            border.width: Tokens.line(Tokens.space.rule, root.s)
            border.color: Tokens.color.darkGray
            clip: true

            PasswordSquares {
                x: root.u(16)
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.reveal
                s: root.s
                count: root.count
                color: Tokens.color.darkGray
                window: field.width - root.u(32)
                caretOn: root.shown
            }
            Label {
                x: root.u(16)
                anchors.verticalCenter: parent.verticalCenter
                visible: root.reveal
                width: field.width - root.u(32)
                elide: Text.ElideLeft
                s: root.s
                role: "standard"
                text: root.secret
            }
        }
        Rectangle {
            id: rule
            x: card.margin
            y: (field.visible ? field.y + field.height : alert.visible ? alert.y + alert.implicitHeight : body.y + body.implicitHeight) + root.u(30)
            width: parent.width - 2 * card.margin
            height: Tokens.vline(Tokens.line(Tokens.space.rule, root.s), root.dpr)
            color: Tokens.color.lightGray
        }
        KeyHints {
            id: hints
            anchors.right: parent.right
            anchors.rightMargin: card.margin
            y: rule.y + rule.height + root.u(16)
            s: root.s
            model: root.keys
        }
    }
}
