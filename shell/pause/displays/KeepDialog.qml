pragma ComponentBehavior: Bound

import QtQuick
import "../../ds"
import "../../ds/base"
import "../../ds/primitives"
import "../../ds/composites"

// The DISPLAYS dialogs (spec 018): "Keep this arrangement?" after Apply (FR-020: Keep or Revert, the
// count read from the compositor, a bar under the card that runs out with it) and "Leave without
// applying?" for Esc with changes (FR-017: Apply, Discard, Stay). spec 007's dialog look: the menu
// dimmed to ×dialogTo, a Card with the mark in the middle, the text, the rows (action OptionRows) and
// its own key hints. The page owns the keys (it ignores a key already held when the dialog opened);
// a click on a row chooses it. The same card shows on every other screen that is on (OtherScreens),
// where only the pointer reaches it.
Item {
    id: root

    property real s: 1
    property real dpr: 1
    property bool shown: false
    property string title: ""
    property string text: ""
    property var rows: []                          // labels
    property int current: 0
    property real fraction: -1                     // the countdown bar, 1 → 0; -1: none
    property var keys: []

    signal chosen(int index)

    function u(v: real): int {
        return Tokens.px(v, s);
    }

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { enabled: !Tokens.instant; NumberAnimation { duration: Tokens.motion.dialogDim; easing.type: Easing.InOutQuad } }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 1 - Tokens.motion.dialogTo)
    }
    MouseArea {                                    // the ink takes the pointer: nothing behind reacts
        anchors.fill: parent
        enabled: root.shown
        acceptedButtons: Qt.AllButtons
    }

    Item {
        id: box
        width: root.u(Tokens.space.confirmW)
        height: hints.y + hints.height + root.u(24)
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)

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
            font.features: ({ "tnum": 1 })
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(size * 1.5)
            wrapMode: Text.Wrap
            textFormat: Text.StyledText
            text: root.text
        }
        Column {
            id: rowColumn
            x: Math.round((parent.width - width) / 2)
            y: body.y + body.implicitHeight + root.u(30)
            width: root.u(Tokens.space.confirmRowsW)
            spacing: root.u(Tokens.space.listItemGap)
            Repeater {
                id: rowRepeater
                model: root.rows
                OptionRow {
                    required property var modelData
                    required property int index
                    width: rowColumn.width
                    s: root.s
                    option: ({ type: "action", label: String(modelData), text: "" })
                    focused: root.current === index
                    onActivated: root.chosen(index)
                }
            }
        }
        Rectangle {
            id: rule
            x: card.margin
            y: rowColumn.y + rowColumn.height + root.u(30)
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
        // The time left (FR-020), along the card's foot.
        Rectangle {
            visible: root.fraction >= 0
            y: parent.height - height
            width: Math.round(parent.width * Math.max(0, Math.min(1, root.fraction)))
            height: root.u(4)
            color: Tokens.color.darkGray
        }
    }

    function rectOf(item: Item): var {
        const p = item.mapToItem(null, 0, 0);
        return { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(item.width), h: Math.round(item.height) };
    }
    function geometry(): var {
        const out = { card: rectOf(box), rows: [] };
        for (let i = 0; i < rowRepeater.count; i++)
            out.rows.push(rectOf(rowRepeater.itemAt(i)));
        return out;
    }
}
