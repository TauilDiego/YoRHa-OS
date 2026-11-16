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
    // No service, no adapter or blocked: the list says why too (D-6), as the Bluetooth row's card does.
    readonly property string emptyText: !Bluetooth.available || !Bluetooth.present || Bluetooth.blocked ? SysBluetooth.reason("power")
        : !Bluetooth.enabled ? tx.offList : Bluetooth.discovering ? tx.searching : tx.noDevices

    function statusOf(d: var): string {
        if (d.state === "pairing")
            return tx.pairing;
        if (d.state === "connecting")
            return tx.connecting;
        if (d.state === "disconnecting")
            return tx.disconnecting;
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
        const note = fail.id === d.id ? (fail.why === "pair" ? tx.failPair : tx.failConnect)
            : !d.paired && !Bluetooth.fixture && !Bluetooth.agentReady ? tx.noAgent : "";
        return { title: d.name, text: tx.deviceDesc, note: note, meta: meta };
    }
    function actionsAt(i: int): var {
        const d = items[i];
        if (!d || d.state === "pairing" || d.state === "connecting" || d.state === "disconnecting")
            return [];
        if (!d.paired)
            return [{ id: "pair", label: tx.pair }];
        return [d.connected ? { id: "disconnect", label: tx.disconnect } : { id: "connect", label: tx.connect }, { id: "forget", label: tx.forget }];
    }
    function run(i: int, action: string): void {
        const d = items[i];
        if (!d)
            return;
        fail = ({ id: "", why: "" });
        if (action === "pair")
            Bluetooth.pair(d.id);
        else if (action === "connect")
            Bluetooth.connectTo(d.id);
        else if (action === "disconnect")
            Bluetooth.disconnectFrom(d.id);
        else if (action === "forget")
            Bluetooth.forget(d.id);
    }
    // The last action that failed ({ id, why: "pair" | "connect" }), told on that device's card.
    property var fail: ({ id: "", why: "" })
    readonly property Connections failures: Connections {
        target: Bluetooth
        function onFailed(id: string, why: string): void {
            root.fail = { id: id, why: why };
        }
    }
    // kinds: confirm (a code to compare), authorize (yes/no, no code), display (a code to type on the
    // device: Enter only hides the dialog), pin / passkey (typed here).
    function askText(a: var): string {
        if (a.kind === "pin")
            return tx.pinText.arg(a.name);
        if (a.kind === "passkey")
            return tx.passkeyText.arg(a.name);
        if (a.kind === "display")
            return tx.displayText.arg(a.name).arg(a.passkey);
        if (a.kind === "authorize" || a.passkey === "")
            return tx.authorizeText.arg(a.name);
        return tx.confirmText.arg(a.name).arg(a.passkey);
    }
    readonly property var ask: Bluetooth.ask ? {
        mode: Bluetooth.ask.kind === "pin" || Bluetooth.ask.kind === "passkey" ? "secret" : "confirm",
        title: tx.pinTitle,
        text: askText(Bluetooth.ask),
        note: ""
    } : null
    function answer(ok: bool, secret: string): void {
        const a = Bluetooth.ask;
        if (!a)
            return;
        if (!ok)
            Bluetooth.cancelPair(a.id);
        else if (a.kind === "pin" || a.kind === "passkey")
            Bluetooth.submitPin(a.id, secret);
        else
            Bluetooth.confirmPasskey(a.id, true);
    }
    // Searching only while the page shows it (FR: no radio left searching).
    // Leaving also says no to a pairing still asking (its dialog shows only here), and the pairing
    // agent lives only while the page shows (Bluetooth.watching).
    onActiveChanged: {
        Bluetooth.watching = active;
        if (active)
            return;
        if (Bluetooth.discovering)
            Bluetooth.setDiscovering(false);
        if (Bluetooth.ask)
            Bluetooth.cancelPair(Bluetooth.ask.id);
        for (const d of Bluetooth.devices)
            if (d.state === "pairing")
                Bluetooth.cancelPair(d.id);
    }
}
