import QtQuick
import "../../services"
import "../../strings"

// spec 021, front D owns this file (FR-045 to FR-047): UPDATE, the version, Update now and the notes.
// FRONT 0 SKELETON: the band and the footer.
PopupContent {
    title: Strings.popup.update
    summary: Updater.latest
    footer: ({ label: Strings.popup.footerKey.arg("Updates"), category: "updates", row: "" })
}
