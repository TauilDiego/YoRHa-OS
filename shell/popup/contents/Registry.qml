import QtQuick
import "../../services"

// spec 021 (contracts/janelinha.md): every popup card's `kind`, with its content and when it exists. One line per kind;
// spec 023 adds sound, network, bluetooth and power here. `order` is the bar's order, left to right (the Tab ring).
QtObject {
    readonly property Component date: Component { DatePopup {} }
    readonly property Component update: Component { UpdatePopup {} }
    readonly property Component tray: Component { TrayPopup {} }
    readonly property Component traymenu: Component { TrayMenu {} }

    Component.onCompleted: {
        Popups.register("date", { component: date, available: () => true, trigger: "clock", order: 10 });
        Popups.register("update", { component: update, available: () => Updater.available, trigger: "update", order: 20 });
        Popups.register("tray", { component: tray, available: () => Tray.enabled && Tray.items.some(i => i.live), trigger: "arrow", order: 30 });
        // the app's own menu: opened from its icon only, never in the Tab ring
        Popups.register("traymenu", { component: traymenu, available: () => Tray.enabled, trigger: "", order: 31, ring: false });
    }
}
