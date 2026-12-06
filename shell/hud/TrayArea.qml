import QtQuick
import "../ds"
import "../services"

// spec 021 (FR-029, FR-030, FR-036 to FR-040): the tray, the drawer's arrow, the pinned icons and the animated drawer.
// FRONT 0 SKELETON: an empty slot (no width, not drawn; a Row skips it). Front C draws it from Tray.
Item {
    property var hud: null
    implicitWidth: 0
    implicitHeight: 0
    visible: false
}
