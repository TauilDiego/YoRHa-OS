pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../ds"
import "../ds/primitives"
import "../services"
import "../strings"

// spec 017 (FR-033, the owner's choice of 03.11 "escurecer + contagem"): the warning before the idle
// lock. On every screen, a layer window "yorha-idle" (not a lock: Idle only warns) with flat black at
// 60% over 1.5 s, no blur, and a band at the bottom in the transmissions' material: "Locking in N s.",
// "Move the mouse or press a key to stay." and the 3 px time line shrinking to the lock. No input at all
// (an empty mask, no keyboard): a key or a motion reaches the program under it, and Idle ends the warning
// on that same input; the veil then leaves in 170 ms. Under the "idle" fixture (warnLeft > 0) it shows
// still, at once, for the screenshots.
Scope {
    id: root

    // Idle and Logind are singletons, made on first use: use them while the shell is being built, so logind is
    // heard (and a sleep that happened with the shell down is seen) before the first frame.
    Component.onCompleted: console.info(`idle: ${Idle.counting ? "counting" : "not counting"}; logind: ${Logind.signalPath || Logind.sessionPath}`)

    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: slot
            required property var modelData
            // Kept a moment after the warning ends, for the fade out.
            property bool fading: false
            active: Idle.warning || fading
            readonly property bool warning: Idle.warning
            onWarningChanged: {
                if (!warning) {
                    fading = true;
                    fadeDone.restart();
                }
            }
            property Timer fadeDone: Timer {
                interval: 200
                onTriggered: slot.fading = false
            }

            PanelWindow {
                id: win
                screen: slot.modelData
                anchors {
                    left: true
                    right: true
                    top: true
                    bottom: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "yorha-idle"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: "transparent"
                mask: Region {}

                readonly property real s: Settings.uiScale * Math.min(1, width / 1920, height / 1080)
                readonly property real dpr: Tokens.scaleOf(slot.modelData?.name ?? "")
                readonly property var nt: Tokens.notify
                readonly property bool still: Tokens.instant || Idle.fixed
                function u(v: real): int {
                    return Tokens.px(v, s);
                }

                // The veil: flat, no blur (constitution VII).
                Rectangle {
                    id: veil
                    anchors.fill: parent
                    color: "black"
                    opacity: 0
                }
                // The band.
                Item {
                    id: band
                    width: win.u(900)
                    height: column.y + column.height + win.u(26)
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: win.u(120)
                    opacity: 0

                    Band {
                        anchors.fill: parent
                        s: win.s
                        dpr: win.dpr
                        block: Tokens.color.lightYellow
                    }
                    Column {
                        id: column
                        x: win.u(50)
                        y: win.u(22)
                        width: parent.width - x - win.u(30)
                        Label {
                            width: parent.width
                            s: win.s
                            role: "bandTitle"
                            textFormat: Text.PlainText
                            text: Strings.lock.lockingIn.arg(Idle.warnLeft)
                            color: Tokens.notify.bandText
                        }
                        Label {
                            width: parent.width
                            s: win.s
                            role: "bandBody"
                            textFormat: Text.PlainText
                            wrapMode: Text.WordWrap
                            text: Strings.lock.stay
                            color: Tokens.notify.bandText2
                        }
                    }
                    // The time left: from the warning's length down to nothing (still under a fixture).
                    Rectangle {
                        id: life
                        x: Tokens.px(win.nt.block, win.s)
                        anchors.bottom: parent.bottom
                        height: win.u(win.nt.lifeH)
                        width: Math.round((parent.width - x) * frac)
                        property real frac: Idle.fixed ? Math.min(1, Idle.warnLeft / 10) : 1
                        color: Tokens.notify.bandText
                    }
                }

                NumberAnimation {
                    id: lifeAnim
                    target: life
                    property: "frac"
                    to: 0
                    easing.type: Easing.Linear
                }
                ParallelAnimation {
                    id: fadeIn
                    NumberAnimation { target: veil; property: "opacity"; to: 0.6; duration: 1500; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: band; property: "opacity"; to: 1; duration: 150; easing.type: Easing.OutCubic }
                }
                ParallelAnimation {
                    id: fadeOut
                    NumberAnimation { target: veil; property: "opacity"; to: 0; duration: 170; easing.type: Easing.OutQuad }
                    NumberAnimation { target: band; property: "opacity"; to: 0; duration: 170 }
                }
                function show(): void {
                    fadeOut.stop();
                    if (still) {
                        veil.opacity = 0.6;
                        band.opacity = 1;
                        return;
                    }
                    fadeIn.start();
                    const left = Math.max(0, Idle.warnEndsAt - Date.now());
                    life.frac = Idle.lead > 0 ? Math.min(1, left / (Idle.lead * 1000)) : 0;
                    lifeAnim.duration = left;
                    lifeAnim.from = life.frac;
                    lifeAnim.start();
                }
                function hide(): void {
                    fadeIn.stop();
                    lifeAnim.stop();
                    if (still) {
                        veil.opacity = 0;
                        band.opacity = 0;
                        return;
                    }
                    fadeOut.start();
                }
                Connections {
                    target: Idle
                    function onWarningChanged(): void {
                        if (Idle.warning)
                            win.show();
                        else
                            win.hide();
                    }
                }
                Component.onCompleted: if (Idle.warning) show()
            }
        }
    }
}
