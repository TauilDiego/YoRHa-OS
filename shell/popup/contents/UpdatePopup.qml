pragma ComponentBehavior: Bound

import QtQuick
import "../../ds"
import "../../ds/primitives"
import "../../ds/base"
import "../../services"
import "../../strings"

// spec 021, front B (FR-062, US9.4): UPDATE, under the bar's ■ UPDATE sign. "You have X." (the version in use), the
// newer version, up to 3 lines of notes (none yet: the update check has no notes to give, see frente-b-pedidos.md),
// then two rows: `Update now ▸` (the same action as SYSTEM › Updates › Update now, specs 014/015: the terminal runs
// `yorha update`) and `Notes ▸` (SYSTEM › Updates). ↑↓ move the kite (wrapping), Enter acts; the pointer selects a row
// once it moves over it.
PopupContent {
    id: root

    title: Strings.popup.update
    summary: Updater.latest
    footer: ({ label: Strings.popup.footerKey.arg("Updates"), category: "updates", row: "" })

    readonly property string current: Updater.current !== "" ? Updater.current : Updater.versionLabel
    readonly property var notes: []              // up to 3 lines, when the check gives them
    property int sel: 0
    readonly property var actions: [
        { id: "update-now", label: Strings.popup.updateNow },
        { id: "notes", label: Strings.popup.notes }
    ]
    rows: actions.map((a, i) => ({ id: a.id, label: a.label, value: i === sel ? "selected" : "", dimmed: false, reason: "" }))

    function act(i: int): void {
        if (actions[i].id === "update-now") {
            Updater.updateNow();
            Popups.close();
        } else {
            Popups.openSystem({ category: "updates", row: "" });
        }
    }
    function keys(event: var): bool {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            const n = actions.length;
            sel = ((sel + (event.key === Qt.Key_Down ? 1 : -1)) % n + n) % n;
            return true;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            act(sel);
            return true;
        }
        return false;
    }

    readonly property int pad: Tokens.px(22, s)
    implicitHeight: column.y + column.implicitHeight + pad

    Column {
        id: column
        y: root.pad
        width: parent.width
        spacing: Tokens.px(10, root.s)

        Label {
            x: root.pad
            s: root.s
            role: "standard"
            color: Tokens.color.darkGray
            text: Strings.popup.youHave.arg(root.current)
        }
        Label {
            x: root.pad
            s: root.s
            role: "cardHeader"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            font.features: ({ "tnum": 1 })
            color: Tokens.color.darkGray
            text: `▸ ${Updater.latest}`
        }
        Repeater {
            model: root.notes.slice(0, 3)
            Label {
                required property string modelData
                x: root.pad
                width: root.width - 2 * root.pad
                elide: Text.ElideRight
                s: root.s
                role: "small"
                color: Tokens.color.mediumGray
                text: modelData
            }
        }
        Item {
            width: parent.width
            height: Tokens.px(4, root.s)
        }
        Repeater {
            model: root.actions
            ListItem {
                id: row
                required property var modelData
                required property int index
                x: root.pad + row.selectorRoom
                width: root.width - 2 * root.pad - row.selectorRoom
                s: root.s
                variant: "plain"
                text: row.modelData.label
                trailing: "▸"
                state: row.index === root.sel ? "hovered" : "normal"
                onHoveredChanged: if (row.hovered) root.sel = row.index
                onClicked: root.act(row.index)
            }
        }
    }
}
