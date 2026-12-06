import QtQuick
import "../ds"
import "../services"

// spec 021 (FR-009 to FR-013): the status icons in the corner (layout, network, Bluetooth, sound, battery), the wheel
// and right click on sound, the tooltip, the plate and the stem.
// FRONT 0 SKELETON: an empty slot (no width, not drawn; a Row skips it). Front A draws it from BarStatus.icons.
Item {
    property var hud: null
    implicitWidth: 0
    implicitHeight: 0
    visible: false
}
