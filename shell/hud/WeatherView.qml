import QtQuick
import "../ds"
import "../services"

// spec 021 (FR-049, FR-052, FR-053): the weather in the center block, a glyph and the temperature in a fixed box; a dash
// without a location or data; the hollow square and ink2 when stale.
// FRONT 0 SKELETON: an empty slot (no width, not drawn). Front D draws it from Weather.state / Weather.reading.
Item {
    property var hud: null
    implicitWidth: 0
    implicitHeight: 0
    visible: false
}
