pragma ComponentBehavior: Bound

import QtQuick
import "../../ds"
import "../../ds/base"
import "../../ds/composites"
import "../../strings"

// The DISPLAYS list (spec 018, FR-002, FR-004): every connected screen, on or not, numbered as on
// the map ("1  eDP-1", the model on the right); a screen that is off is dimmed and still takes the
// cursor. The page drives it (`keysEnabled: false`): Enter (or a click on the current one) opens its
// options in place of the list.
// The rows fit (the menus rule): the list is as wide as its widest row needs, from the usual list
// width up to `maxWidth` (the page's cap); past it, the label scrolls (ListItem's ScrollingLabel).
// Until 17.11 it was the fixed list width, and "1  Virtual-1" with "QEMU Monitor" was cut.
GroupedList {
    id: root

    property var screens: []                      // Arrange.effective of every screen

    keysEnabled: false
    wrap: false
    // The rows as text: a draft change that moves or resizes a screen leaves it equal, so the list's
    // rows stay the same items (a new array would rebuild every row in the frame a card starts to slide).
    readonly property string rowsKey: JSON.stringify(screens.map(e => ({
        label: Strings.displays.listItem.arg(e.number).arg(e.name),
        trailing: e.label,
        dim: !e.enabled
    })))
    model: JSON.parse(rowsKey)

    property real maxWidth: implicitWidth
    // ListItem's label room leaves out one more pad than its implicitWidth counts when there is a
    // trailing text, and a measure taken before the weight axis applies comes out a few px short
    // (audit D-11): both go in as slack.
    readonly property int slack: Tokens.px(16 + 4, s)
    readonly property int fitWidth: Math.round(Math.min(Math.max(maxWidth, implicitWidth),
        Math.max(implicitWidth, itemX + Math.ceil(meter.implicitWidth) + slack + shadowRoom)))

    // The rows' natural widths, never drawn: a Column is as wide as its widest child.
    Column {
        id: meter
        opacity: 0
        enabled: false
        Repeater {
            model: root.model
            ListItem {
                required property var modelData
                s: root.s
                trailingRole: root.trailingRole
                text: String(modelData.label ?? "")
                trailing: String(modelData.trailing ?? "")
            }
        }
    }
}
