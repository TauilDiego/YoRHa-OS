pragma Singleton

import QtQuick
import Quickshell
import "../strings"

// spec 020: SYSTEM › Network's fixed rows, from Network (front A owns this file). Keys: wifi (toggle),
// wired (info), airplane (toggle). The live list of networks is the page's (NetworkPane), not a row.
Singleton {
    id: root

    function levelsOf(key: string): var {
        return [];
    }
    function labelsOf(key: string): var {
        return [];
    }
    function levelOf(key: string): var {
        if (!Network.available)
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
        if (!Network.available)
            return false;
        if (key === "wifi")
            return Network.wifiPresent && !Network.wifiBlocked;
        if (key === "wired")
            return Network.wired.present;
        return true;
    }
    function reason(key: string): string {
        if (!Network.available)
            return Network.reason !== "" ? Network.reason : Strings.network.noService;
        if (key === "wifi" && !Network.wifiPresent)
            return Strings.network.noWifi;
        if (key === "wifi" && Network.wifiBlocked)
            return Strings.network.wifiBlocked;
        if (key === "wired" && !Network.wired.present)
            return Strings.network.noCable;
        return "";
    }
    function note(key: string): string {
        return "";
    }
    function metaOf(key: string): var {
        const w = Network.wired;
        if (key === "wired" && w.present && w.cable)
            return [{ label: Strings.network.speed, value: w.speed > 0 ? `${w.speed} Mb/s` : "—" }];
        const c = Network.current;
        if (key === "wifi" && c)
            return [{ label: Strings.network.connected, value: c.ssid }, { label: Strings.network.address, value: c.ip || "—" }];
        return [];
    }
}
