import QtQuick
import "../../services"
import "../../strings"

// spec 021, front D owns this file (FR-041 to FR-044, FR-050): DATE, the month with today marked and, with weather, the
// conditions now and the next days. FRONT 0 SKELETON: the band only.
PopupContent {
    title: Strings.popup.date
    summary: Clock.dateText
    footer: null
}
