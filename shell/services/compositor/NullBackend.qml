pragma ComponentBehavior: Bound

import QtQuick
import "displays.js" as DisplaysJs

// The compositor adapter's backend when no known compositor is running (contracts/compositor.md
// §1): empty lists, no title, and every action refused by its capabilities. The bar and the pause
// menu still open (on the first screen), with nothing to show.
Item {
    id: root

    readonly property string name: "none"
    readonly property var capabilities: ({
        workspaceModel: "numbered",
        canFloat: false,
        canMoveToWorkspace: false,
        actsOnAnyWindow: false,
        hasGeometry: "none",
        fullscreenKnown: false,
        keyboardLayouts: false,
        // spec 019 (contracts/compositor-adapter.md): rows that need these disappear (FR-045)
        keyboardOptions: false,
        shortcutsList: false,
        configFile: false,
        // spec 017 (contracts/adaptador.md): the lock screen, the idle screen power and the lid
        sessionLock: false,
        screenPower: false,
        lidSwitch: false,
        monitorSet: false,          // spec 018: no compositor side; the DISPLAYS tab and its shortcut go (FR-061)
        nightLight: false           // spec 019, luz-noturna: the Night light rows go (FR-065)
    })
    readonly property var monitors: []
    readonly property var workspaces: []
    readonly property var windows: []
    readonly property string activeTitle: ""
    readonly property bool fullscreen: false

    // spec 013 (front C): no keyboard layouts to read or set
    readonly property var keyboardLayouts: []
    readonly property int keyboardLayoutIndex: -1       // spec 021 (front A)
    signal changed()
    function setKeyboardLayouts(list: var): string {
        return "error: no compositor";
    }
    function refreshKeyboardLayouts(): void {
    }

    // spec 019: no config file to read; what was saved stays saved, and nothing is compared (FR-046)
    readonly property string sessionId: ""
    readonly property var configValues: null
    readonly property var shortcuts: []
    readonly property string shortcutModifier: ""
    signal configRead(var values, string trigger, var errors)
    signal configWriteDone(bool ok, string error)
    function readConfig(trigger: string): void {
    }
    function setConfigValues(map: var): string {
        return "error: no compositor";
    }

    // spec 017: nothing to lock, power off or read
    readonly property bool lockRestore: false
    readonly property bool lockRestoreKnown: true
    readonly property var screenPowerStates: ({})
    readonly property var lidState: null
    function setScreenPower(on: bool, screens: var): string {
        return "error: no compositor";
    }
    function refreshScreenPower(): void {
    }

    // spec 018 (contracts/adaptador.md): nothing to arrange; every request answers that.
    readonly property var displays: DisplaysJs.empty("none")
    property bool displaysWatching: false
    signal displaysRead(var status)
    signal displaysDone(string op, bool ok, string text)
    function refreshDisplays(): void {
    }
    function displaysTry(arrangement: var, ms: int): void {
        displaysDone("try", false, "error: no compositor");
    }
    function displaysKeep(): void {
        displaysDone("keep", false, "error: no compositor");
    }
    function displaysRevert(): void {
        displaysDone("revert", false, "error: no compositor");
    }
    function displaysForgetSet(): void {
        displaysDone("forget", false, "error: no compositor");
    }
    function focusMonitor(name: string): void {
    }

    // spec 019, luz-noturna (contracts/compositor-adapter.md): no colour tool to drive.
    readonly property var nightLightState: ({ running: false, pid: 0, kelvin: 0, error: "", tries: 0, ready: true })
    function nightLightSet(kelvin: int): void {
    }
    function nightLightRefresh(): void {
    }
    function nightLightCleanup(): void {
    }

    function activeIndexOn(monitorName: string): int {
        return 0;
    }
    function refresh(what: string): void {
    }
    function focusWorkspace(key: string): void {
    }
    function focusWindow(id: string): void {
    }
    function moveWindow(id: string, key: string): void {
    }
    function toggleFloating(id: string): void {
    }
    function closeWindow(id: string): void {
    }
    function validId(id: string): bool {
        return false;
    }
}
