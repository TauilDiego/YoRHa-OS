pragma Singleton

import QtQuick
import Quickshell
import "../strings"

// spec 020: SYSTEM › Network's fixed rows, from Network (front A owns this file). Keys: wifi (toggle),
// wired (info), airplane (toggle). The live list of networks is the page's (NetworkPane), not a row.
// Wired doesn't need NetworkManager: without it, Network reads the cable from the kernel (front A), so
// the row keeps showing the cable and its address while Wi-Fi and Airplane mode dim with the reason.
Singleton {
    id: root

    function levelsOf(key: string): var {
        return [];
    }
    function labelsOf(key: string): var {
        return [];
    }
    function levelOf(key: string): var {
        if (!Network.available && key !== "wired")
            return null;
        if (key === "wifi")
            return Network.wifiPresent ? Network.wifiEnabled : null;
        if (key === "airplane")
            return Network.airplane;
        if (key === "wired") {
            const w = Network.wired;
            if (!w.present)
                return Strings.network.noCable;
            if (!w.cable)
                return Strings.network.cableOut;
            return w.ip !== "" ? w.ip : Strings.network.cableNoIp;
        }
        return null;
    }
    function setLevel(key: string, level: var): void {
        if (key === "wifi")
            Network.setWifi(level === true);
        else if (key === "airplane")
            Network.setAirplane(level === true);
    }
    function available(key: string): bool {
        if (key === "wired")
            return Network.wired.present;
        if (!Network.available)
            return false;
        if (key === "wifi")
            return Network.wifiPresent && !Network.wifiBlocked;
        return true;
    }
    function reason(key: string): string {
        if (key === "wired")
            return Network.wired.present ? "" : Strings.network.noCable;
        if (!Network.available)
            return Network.reason !== "" ? Network.reason : Strings.network.noService;
        if (key === "wifi" && !Network.wifiPresent)
            return Network.wifiAdapterFailed ? Strings.network.wifiFailed : Strings.network.noWifi;
        if (key === "wifi" && Network.wifiBlocked)
            return Strings.network.wifiBlocked;
        return "";
    }
    function note(key: string): string {
        if (key === "airplane" && Network.airplane)
            return Strings.network.airplaneNote;
        return "";
    }
    function metaOf(key: string): var {
        const w = Network.wired;
        if (key === "wired" && w.present && w.cable)
            return [{ label: Strings.network.device, value: w.name || "—" }, { label: Strings.network.speed, value: w.speed > 0 ? `${w.speed} Mb/s` : "—" }];
        const c = Network.current;
        if (key === "wifi" && c)
            return [{ label: Strings.network.connected, value: c.ssid }, { label: Strings.network.address, value: c.ip || "—" }];
        return [];
    }
}
