import QtQuick
import "../services"
import "../strings"

// spec 020, front A owns this file (contracts/pane.md): what SYSTEM › Network's live list shows and
// does. SettingsPage draws it (LiveList, the actions menu, SecretDialog) and asks this object for the
// rows, the card of a row, its actions and the dialog to show.
QtObject {
    id: root

    property bool active: false                   // the page shows this category
    readonly property var tx: Strings.network
    readonly property string caption: tx.listCaption
    readonly property bool busy: Network.scanning
    readonly property var items: Network.networks
    readonly property string emptyText: !Network.available ? "" : !Network.wifiPresent ? tx.noWifi
        : !Network.wifiEnabled ? tx.wifiOffList : Network.scanning ? tx.scanning : tx.noNetworks

    function statusOf(n: var): string {
        if (n.state === "connecting")
            return tx.connecting;
        if (n.connected)
            return tx.connected;
        if (n.known)
            return tx.saved;
        return n.secure ? tx.secured : tx.open;
    }
    // The signal in 4 squares (filled ■, empty □), the game's meters in text.
    function barsText(b: int): string {
        return "■".repeat(b) + "□".repeat(4 - b);
    }
    readonly property var rows: items.map(n => ({
        id: n.id,
        label: n.ssid,
        text: `${statusOf(n)}  ${barsText(n.bars)}`,
        dim: false
    }))
    function cardAt(i: int): var {
        const n = items[i];
        if (!n)
            return null;
        const meta = [
            { label: tx.signal, value: tx.bars[n.bars] },
            { label: tx.security, value: n.secure ? n.security : tx.open }
        ];
        if (n.connected)
            meta.push({ label: tx.address, value: n.ip || "—" });
        return { title: n.ssid, text: tx.networkDesc, note: n.state === "failed" ? tx.failed : "", meta: meta };
    }
    function actionsAt(i: int): var {
        const n = items[i];
        if (!n || n.state === "connecting")
            return [];
        const out = [];
        if (n.connected)
            out.push({ id: "disconnect", label: tx.disconnect });
        else
            out.push({ id: "connect", label: tx.connect });
        if (n.known)
            out.push({ id: "forget", label: tx.forget });
        return out;
    }
    function run(i: int, action: string): void {
        const n = items[i];
        if (!n)
            return;
        if (action === "connect")
            Network.connectTo(n.id);
        else if (action === "disconnect")
            Network.disconnectFrom(n.id);
        else if (action === "forget")
            Network.forget(n.id);
    }
    // The dialog to show, or null: { mode, title, text, note }
    readonly property var ask: Network.ask ? {
        mode: "secret",
        title: tx.passwordTitle,
        text: tx.passwordText.arg(Network.ask.ssid),
        note: Network.ask.reason === "wrong" ? tx.wrongPassword : Network.ask.reason === "short" ? tx.tooShort : ""
    } : null
    function answer(ok: bool, secret: string): void {
        if (!Network.ask)
            return;
        if (ok)
            Network.submitSecret(Network.ask.id, secret);
        else
            Network.cancelSecret();
    }
    onActiveChanged: if (active) Network.scan()
}
