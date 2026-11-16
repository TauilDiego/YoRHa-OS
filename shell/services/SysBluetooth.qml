pragma Singleton

import QtQuick
import Quickshell
import "../strings"

// spec 020: SYSTEM › Bluetooth's fixed rows, from Bluetooth (front B owns this file). Keys: power
// (toggle), discover (toggle, "Pair a device": searching while on). The devices are the page's list.
Singleton {
    id: root

    function levelsOf(key: string): var {
        return [];
    }
    function labelsOf(key: string): var {
        return [];
    }
    function levelOf(key: string): var {
        if (!available(key))
            return null;
        if (key === "power")
            return Bluetooth.enabled;
        if (key === "discover")
            return Bluetooth.discovering;
        return null;
    }
    function setLevel(key: string, level: var): void {
        if (key === "power")
            Bluetooth.setEnabled(level === true);
        else if (key === "discover")
            Bluetooth.setDiscovering(level === true);
    }
    function available(key: string): bool {
        return Bluetooth.available && Bluetooth.present && !Bluetooth.blocked && (key !== "discover" || Bluetooth.enabled);
    }
    function reason(key: string): string {
        if (!Bluetooth.available)
            return Bluetooth.reason !== "" ? Bluetooth.reason : Strings.bluetooth.noService;
        if (!Bluetooth.present)
            return Strings.bluetooth.noAdapter;
        if (Bluetooth.blocked)
            return Strings.bluetooth.blocked;
        if (key === "discover" && !Bluetooth.enabled)
            return Strings.bluetooth.needsOn;
        return "";
    }
    function note(key: string): string {
        return "";
    }
    function metaOf(key: string): var {
        return [];
    }
}
