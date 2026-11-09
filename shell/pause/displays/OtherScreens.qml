pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../ds"

// What DISPLAYS shows on the screens the menu isn't on (spec 018): Identify's big number (US3.10)
// and, during a trial, the "Keep this arrangement?" dialog (FR-020: on every screen that is on). One
// overlay window per screen, only while there is something to show; with only the number it takes no
// input, with the dialog the pointer can choose Keep or Revert (the keyboard stays with the menu).
// Which number a screen gets: the screen of Displays with its port; under fixtures, whose ports
// aren't the VM's, the one in the same place in the list.
Item {
    id: root

    property string menuScreen: ""                 // the menu's own screen
    property var screens: []                       // Displays.screens (numbered)
    property bool identifying: false
    property bool trialShown: false
    property string dialogTitle: ""
    property string dialogText: ""
    property var dialogRows: []
    property int dialogCurrent: 0
    property real dialogFraction: -1
    property var dialogKeys: []

    signal chosen(int index)

    readonly property var others: (identifying || trialShown) ? Quickshell.screens.filter(sc => sc.name !== menuScreen) : []
    // The names of the screens a dialog is on, for `displays dump` (trial.shownOn).
    readonly property var dialogOn: trialShown ? others.map(sc => sc.name) : []

    function numberFor(name: string): var {
        const all = Quickshell.screens.map(sc => sc.name);
        let sc = screens.find(x => x.name === name);
        if (!sc)
            sc = screens[all.indexOf(name)] ?? null;
        return sc ? { number: sc.number, port: sc.name } : { number: 0, port: name };
    }

    Variants {
        model: root.others
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property real s: Math.min((modelData?.width ?? 1920) / 1920, (modelData?.height ?? 1080) / 1080)
            readonly property real dpr: Tokens.scaleOf(modelData?.name ?? "")
            readonly property var who: root.numberFor(modelData?.name ?? "")
            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "yorha-displays"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"
            mask: root.trialShown ? null : noInput
            Region {
                id: noInput
            }

            KeepDialog {
                anchors.fill: parent
                s: win.s
                dpr: win.dpr
                shown: root.trialShown
                title: root.dialogTitle
                text: root.dialogText
                rows: root.dialogRows
                current: root.dialogCurrent
                fraction: root.dialogFraction
                keys: []
                onChosen: index => root.chosen(index)
            }
            Identify {
                anchors.centerIn: parent
                s: win.s
                number: win.who.number
                port: win.who.port
                shown: root.identifying && !root.trialShown
            }
        }
    }
}
