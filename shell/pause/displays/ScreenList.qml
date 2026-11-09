pragma ComponentBehavior: Bound

import QtQuick
import "../../ds"
import "../../ds/composites"
import "../../strings"

// The DISPLAYS list (spec 018, FR-002, FR-004): every connected screen, on or not, numbered as on
// the map ("1  eDP-1", the model on the right); a screen that is off is dimmed and still takes the
// cursor. The page drives it (`keysEnabled: false`): Enter (or a click on the current one) opens its
// options in place of the list.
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
}
