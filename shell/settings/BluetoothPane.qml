import QtQuick
import "../services"
import "../strings"

// spec 020, front B owns this file (contracts/pane.md): what SYSTEM › Bluetooth's live list shows and
// does. SettingsPage draws it (LiveList, the actions menu, SecretDialog) and asks this object for the
// rows, the card of a row, its actions and the dialog to show.
QtObject {
    id: root

    property bool active: false                   // the page shows this category
    readonly property var tx: Strings.bluetooth
    readonly property string caption: tx.listCaption
    readonly property bool busy: Bluetooth.discovering
    readonly property var items: Bluetooth.devices
    readonly property string emptyText: !Bluetooth.available || !Bluetooth.present ? ""
        : !Bluetooth.enabled ? tx.offList : Bluetooth.discovering ? tx.searching : tx.noDevices

    function statusOf(d: var): string {
        if (d.state === "pairing")
            return tx.pairing;
        if (d.state === "connecting")
            return tx.connecting;
        if (d.connected)
            return d.battery >= 0 ? `${tx.connected} ${d.battery}%` : tx.connected;
        return d.paired ? tx.paired : tx.nearby;
    }
    readonly property var rows: items.map(d => ({ id: d.id, label: d.name, text: statusOf(d), dim: false }))
    function cardAt(i: int): var {
        const d = items[i];
        if (!d)
            return null;
        const meta = [{ label: tx.kind, value: tx.kinds[d.kind] ?? tx.kinds.other }, { label: tx.address, value: d.id }];
        if (d.battery >= 0)
            meta.push({ label: tx.battery, value: `${d.battery}%` });
        return { title: d.name, text: tx.deviceDesc, note: "", meta: meta };
    }
    function actionsAt(i: int): var {
        const d = items[i];
        if (!d || d.state === "pairing" || d.state === "connecting")
            return [];
        if (!d.paired)
            return [{ id: "pair", label: tx.pair }];
        return [d.connected ? { id: "disconnect", label: tx.disconnect } : { id: "connect", label: tx.connect }, { id: "forget", label: tx.forget }];
    }
    function run(i: int, action: string): void {
        const d = items[i];
        if (!d)
            return;
        if (action === "pair")
            Bluetooth.pair(d.id);
        else if (action === "connect")
            Bluetooth.connectTo(d.id);
        else if (action === "disconnect")
            Bluetooth.disconnectFrom(d.id);
        else if (action === "forget")
            Bluetooth.forget(d.id);
    }
    readonly property var ask: Bluetooth.ask ? {
        mode: Bluetooth.ask.kind === "pin" ? "secret" : "confirm",
        title: tx.pinTitle,
        text: Bluetooth.ask.kind === "pin" ? tx.pinText.arg(Bluetooth.ask.name) : tx.confirmText.arg(Bluetooth.ask.name).arg(Bluetooth.ask.passkey),
        note: ""
    } : null
    function answer(ok: bool, secret: string): void {
        const a = Bluetooth.ask;
        if (!a)
            return;
        if (!ok)
            Bluetooth.cancelPair(a.id);
        else if (a.kind === "pin")
            Bluetooth.submitPin(a.id, secret);
        else
            Bluetooth.confirmPasskey(a.id, true);
    }
    // Searching only while the page shows it (FR: no radio left searching).
    onActiveChanged: if (!active && Bluetooth.discovering) Bluetooth.setDiscovering(false)
}
