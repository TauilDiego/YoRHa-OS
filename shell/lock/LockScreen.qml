pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../ds"
import "../popup"
import "../services"
import "../strings"

// spec 017 (FR-001 to FR-013, FR-058 to FR-063, FR-071): the lock screen.
//   - One WlSessionLock (Quickshell's ext-session-lock-v1) bound to Lock.sessionLocked, with one surface
//     per screen, made by the compositor for every screen, a new one included, paper from its first frame
//     (FR-058). The card's screen (the screen in focus when it locked, FR-059) draws the Status and the
//     Authentication cards and the key bar; the others, the paper, the header, the clock and the mark
//     (FR-061). Every surface takes keys and hands them to Lock (B14: the compositor gives the keyboard to
//     one surface, not always the card's, FR-060).
//   - The overlay (namespace yorha-popup, no compositor animation): the pause menu's triangles turn the
//     same paper in over the desktop before the lock when the menu asked (0.3 s, the keys held, FR-005),
//     and out over the unlocked desktop after the panels left (0.23 s, FR-006). It stays whole between
//     the triangles and the lock, so no frame of the desktop shows in between (B13). Every other lock (the
//     cut) puts it up whole for a moment first, for the same reason: Hyprland draws the desktop between a
//     lock's request and its surfaces' first frame (after a crash, too).
//   - Under the "lock" fixture nothing locks: the same view shows in "yorha-lock-preview" layer windows.
// The game's size by each screen's height (FR-063); the thin lines through Tokens.vline (Rule, FR-013).
Scope {
    id: root

    WlSessionLock {
        id: sessionLock
        locked: Lock.sessionLocked
        onSecureChanged: Lock.setSecure(secure)

        WlSessionLockSurface {
            id: surface
            // The screen, through a var (qmllint doesn't see `name` on QuickshellScreenInfo here).
            readonly property var info: screen
            color: Tokens.color.darkYellow
            // After a crash (source restore) the compositor shows the desktop between the new lock's request and
            // its surfaces' first frame (seen on 0.57: one frame, with the new shell's bar and wallpaper). The
            // view is then made asynchronously, so the first frame is the paper's color alone and comes at once.
            readonly property string screenName: String(info?.name ?? "")
            Loader {
                id: surfaceView
                anchors.fill: parent
                focus: true
                asynchronous: Lock.source === "restore"
                onLoaded: (item as LockView).takeFocus()
                sourceComponent: Component {
                    LockView {
                        focus: true
                        screenName: surface.screenName
                        takesKeys: true
                    }
                }
            }

            // After a wake (FR-075): the frames this surface's window really presents are counted, a frame is asked
            // for, and the view is made again when Lock says so (the surface and the lock stay).
            readonly property var win: surfaceView.Window.window
            Connections {
                target: surface.win
                enabled: Lock.wakeWatching
                ignoreUnknownSignals: true
                function onFrameSwapped(): void {
                    Lock.surfaceFrame(surface.screenName);
                }
            }
            Connections {
                target: Lock
                function onWakeFrameWanted(): void {
                    surface.win?.update();
                }
                function onViewsRebuildWanted(): void {
                    surfaceView.active = false;
                    surface.win?.releaseResources();
                    surfaceView.active = true;
                }
            }
            // Known to Lock by screen name (the screen comes after the surface is made).
            property string registered: ""
            function register(): void {
                if (registered === screenName)
                    return;
                if (registered !== "")
                    Lock.surfaceDown(registered);
                registered = screenName;
                if (registered !== "")
                    Lock.surfaceUp(registered);
            }
            onScreenNameChanged: register()
            Component.onCompleted: register()
            Component.onDestruction: if (registered !== "") Lock.surfaceDown(registered)
        }
    }

    // The preview (FR-071): a layer window per screen, never a lock.
    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: slot
            required property var modelData
            active: Lock.preview && Lock.covering

            PanelWindow {
                id: preview
                screen: slot.modelData
                anchors {
                    left: true
                    right: true
                    top: true
                    bottom: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "yorha-lock-preview"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: Tokens.color.darkYellow
                LockView {
                    anchors.fill: parent
                    screenName: String(slot.modelData?.name ?? "")
                }
            }
        }
    }

    // The triangles' overlay, one per screen.
    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: tslot
            required property var modelData
            active: Lock.overlay !== ""

            PanelWindow {
                id: tris
                screen: tslot.modelData
                anchors {
                    left: true
                    right: true
                    top: true
                    bottom: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "yorha-popup"
                // Entering, the keys stop here: nothing reaches a program during the triangles (FR-005) nor while the
                // paper waits for the lock (the cut). Leaving, the keys go back to the windows.
                WlrLayershell.keyboardFocus: Lock.overlay === "in" || Lock.liveState === "requested" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                color: "transparent"

                readonly property string mode: Lock.overlay
                readonly property real s: height / 1080
                readonly property real duration: mode === "in" ? Tokens.motion.openTris : Tokens.motion.closeTris
                property real t: 0
                property int seed: Math.floor(Math.random() * 100000)

                function play(): void {
                    anim.stop();
                    if (mode !== "in" && mode !== "out")
                        return;
                    t = 0;
                    seed = Math.floor(Math.random() * 100000);
                    anim.to = duration;
                    anim.duration = Math.max(1, duration);
                    anim.start();
                }
                onModeChanged: play()
                Component.onCompleted: play()

                NumberAnimation {
                    id: anim
                    target: tris
                    property: "t"
                    from: 0
                    onFinished: {
                        if (tris.mode === "in")
                            Lock.entryDone();
                        else if (tris.mode === "out")
                            Lock.exitDone();
                    }
                }

                LockPaper {
                    id: paper
                    anchors.fill: parent
                    s: tris.s
                }
                TriangleReveal {
                    anchors.fill: parent
                    target: paper
                    s: tris.s
                    dpr: Tokens.scaleOf(String(tslot.modelData?.name ?? ""))
                    mode: tris.mode === "in" ? "open" : tris.mode === "out" ? "close" : "off"
                    elapsed: tris.t
                    duration: tris.duration
                    seed: tris.seed
                }
            }
        }
    }

    // What every surface draws: the paper, the header and the clock; on the card's screen, the cards and
    // the key bar. The panels rise in (350 ms, 100 ms apart) and leave in 120 ms (FR-005, FR-006); under a
    // fixture they are in place at once, and reduced motion only fades them (FR-013).
    component LockView: FocusScope {
        id: view

        property string screenName: ""
        property bool takesKeys: false
        readonly property real s: height / 1080
        readonly property bool hasCard: screenName !== "" && screenName === Lock.cardScreen
        property bool shown: false

        function u(v: real): int {
            return Tokens.px(v, view.s);
        }
        function takeFocus(): void {
            if (takesKeys)
                keys.forceActiveFocus();
        }

        Component.onCompleted: {
            if (Tokens.frozen)
                shown = true;
            else
                Qt.callLater(() => view.shown = true);
        }

        Item {
            id: content
            anchors.fill: parent

            LockPaper {
                anchors.fill: parent
                s: view.s
            }

            // The header: "LOCKED" and "-Session" (the login's title, FR-010).
            Rise {
                shown: view.shown
                s: view.s
                x: view.u(65.28)
                y: view.u(119)
                height: view.u(101)
                width: head.width
                delay: 0
                Row {
                    id: head
                    height: parent.height
                    spacing: view.u(19.2)
                    Item {
                        width: title.implicitWidth
                        height: parent.height
                        LockLabel {
                            x: Math.round(6.72 * view.s)
                            y: title.y + Math.round(6.72 * view.s)
                            s: view.s
                            size: 65.28
                            spacing: 4.8
                            weight: Font.ExtraBold
                            color: Qt.rgba(0x7E / 255, 0x7E / 255, 0x74 / 255, 0.35)
                            text: title.text
                        }
                        LockLabel {
                            id: title
                            anchors.verticalCenter: parent.verticalCenter
                            s: view.s
                            size: 65.28
                            spacing: 4.8
                            weight: Font.ExtraBold
                            text: Strings.lock.title
                        }
                    }
                    LockLabel {
                        y: parent.height - view.u(26) - implicitHeight
                        s: view.s
                        size: 24.96
                        spacing: 1.92
                        weight: Font.Medium
                        text: Strings.lock.subtitle
                    }
                }
            }

            // The clock, the date and the mark, centered.
            Rise {
                shown: view.shown
                s: view.s
                y: view.u(288)
                width: parent.width
                height: clock.implicitHeight
                delay: 200
                LockClock {
                    id: clock
                    anchors.horizontalCenter: parent.horizontalCenter
                    s: view.s
                    mode: Settings.lockClock
                }
            }

            // The Status card, left.
            Rise {
                shown: view.shown
                s: view.s
                x: view.u(65.28)
                y: view.u(230.4)
                width: view.u(422.4)
                height: status.implicitHeight
                delay: 100
                visible: view.hasCard && Settings.lockInfo !== "none"
                StatusCard {
                    id: status
                    width: parent.width
                    s: view.s
                    info: Settings.lockInfo
                }
            }

            // The Authentication card, right.
            Rise {
                shown: view.shown
                s: view.s
                x: parent.width - view.u(65.28) - width
                y: view.u(230.4)
                width: view.u(499.2)
                height: auth.implicitHeight
                delay: 300
                visible: view.hasCard
                AuthCard {
                    id: auth
                    width: parent.width
                    s: view.s
                }
            }

            // The key bar: the phrase on the left, Enter Unlock and Esc Clear on the right (FR-008; the phrase
            // follows the card's state as in the approved prototype, D3).
            Rise {
                shown: view.shown
                s: view.s
                x: view.u(65.28)
                y: view.u(1040)
                width: parent.width - 2 * view.u(65.28)
                height: view.u(40)
                delay: 0
                // No key since a wake (FR-077): the way out from a TTY, on every screen.
                visible: view.hasCard || Lock.noKeysHint
                LockLabel {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    s: view.s
                    size: 18.24
                    spacing: 1.536
                    weight: Font.Normal
                    color: Tokens.color.mediumGray
                    text: Lock.noKeysHint ? Strings.lock.noKeys.arg(Product.cmd)
                        : Lock.card === "checking" ? Strings.lock.hintChecking
                        : Lock.card === "lockedOut" ? Strings.lock.hintLockedOut : Strings.lock.hint
                }
                Row {
                    visible: view.hasCard
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: view.u(30)
                    KeyHint {
                        s: view.s
                        key: Strings.lock.keyEnter
                        label: Strings.lock.unlock
                    }
                    KeyHint {
                        s: view.s
                        key: Strings.lock.keyEsc
                        label: Strings.lock.clear
                    }
                }
            }
        }

        // A wrong password: the bands over the card's screen.
        Interference {
            id: interference
            anchors.fill: parent
            s: view.s
            source: content
        }
        Connections {
            target: Lock
            function onFailedAttempt(): void {
                if (view.hasCard)
                    interference.run();
            }
        }

        // The keys of this surface go to the card, wherever it is (B14, FR-060).
        Item {
            id: keys
            anchors.fill: parent
            focus: view.takesKeys
            Component.onCompleted: if (view.takesKeys) forceActiveFocus()
            // FR-078: when the seat loses its keyboard and gets it back (a VT switch; nvidia-sleep.sh does one
            // around every suspend), Qt deactivates this window and never activates it again, though the
            // compositor gives the surface the new keyboard and sends it the keys: with no active focus item they
            // reach nothing (11.11, the owner's notebook; reproduced in the VM with chvt, in any Quickshell lock).
            // So the focus comes back as soon as it goes while the session is locked: the keys then reach this
            // item even in an inactive window (Serpantinum's lock screen does the same).
            onActiveFocusChanged: if (!activeFocus && view.takesKeys && Lock.sessionLocked) Qt.callLater(keys.takeBack)
            function takeBack(): void {
                if (activeFocus || !view.takesKeys || !Lock.sessionLocked)
                    return;
                forceActiveFocus();
                console.info("lock: the keys taken back on " + view.screenName + " (its window lost the focus)");
            }
            Keys.onPressed: event => {
                event.accepted = true;
                Lock.keyArrived();
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    Lock.submit();
                else if (event.key === Qt.Key_Escape)
                    Lock.clear();
                else if (event.key === Qt.Key_Backspace)
                    Lock.backspace();
                else if (event.key === Qt.Key_CapsLock)
                    Lock.noteKey("", false);
                else if (event.text !== "" && (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) === 0) {
                    Lock.noteKey(event.text, (event.modifiers & Qt.ShiftModifier) !== 0);
                    Lock.type(event.text);
                }
            }
        }
    }

    // A panel: rises 19 game px while it fades in, after `delay`; leaves by fading in 120 ms.
    component Rise: Item {
        id: rise
        property int delay: 0
        property bool shown: false
        property real s: 1
        readonly property bool up: shown && !Lock.panelsLeaving
        readonly property bool moves: !Tokens.instant
        readonly property bool fades: !Tokens.frozen

        opacity: up ? 1 : 0
        transform: Translate {
            y: rise.moves && !rise.shown ? Math.round(19 * rise.s) : 0
            Behavior on y {
                enabled: rise.moves
                SequentialAnimation {
                    PauseAnimation { duration: rise.delay }
                    NumberAnimation { duration: 350; easing.type: Easing.OutQuad }
                }
            }
        }
        Behavior on opacity {
            enabled: rise.fades
            SequentialAnimation {
                PauseAnimation { duration: rise.up ? rise.delay : 0 }
                NumberAnimation { duration: rise.up ? 350 : 120; easing.type: rise.up ? Easing.OutQuad : Easing.Linear }
            }
        }
    }

    // A key hint of the bar: the key in an ink box, then what it does.
    component KeyHint: Row {
        id: hint
        property string key
        property string label
        property real s: 1
        spacing: Tokens.px(9, s)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: keyText.implicitWidth + 2 * Tokens.px(8, hint.s)
            height: keyText.implicitHeight + 2 * Tokens.px(1, hint.s)
            color: Tokens.color.darkGray
            LockLabel {
                id: keyText
                anchors.centerIn: parent
                s: hint.s
                size: 15.36
                weight: Font.Medium
                color: Tokens.color.lightYellow
                text: hint.key
            }
        }
        LockLabel {
            anchors.verticalCenter: parent.verticalCenter
            s: hint.s
            size: 18.24
            spacing: 1.536
            weight: Font.Normal
            color: Tokens.color.mediumGray
            text: hint.label
        }
    }
}
