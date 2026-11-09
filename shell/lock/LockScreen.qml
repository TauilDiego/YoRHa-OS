pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../ds"
import "../services"
import "../strings"

// spec 017 (FR-001, FR-058, FR-071): the lock screen. One WlSessionLock (Quickshell's
// ext-session-lock-v1) bound to Lock's state, with one surface per screen, made by the compositor for
// every screen, including one that appears while locked. Under the "lock" fixture nothing locks: the
// same surfaces show in "yorha-lock-preview" layer windows instead, so the states can be screenshot.
// Front 0 is the skeleton (paper, the header and the screen's name); front A draws the screen of the
// prototype (LockPaper, LockClock, StatusCard, AuthCard, PasswordSquares) and the entry and exit.
Scope {
    id: root

    // The real lock: only without a fixture (Lock never covers without one in front 0).
    WlSessionLock {
        id: sessionLock
        locked: !Lock.preview && Lock.covering
        onSecureChanged: Lock.setSecure(secure)

        WlSessionLockSurface {
            id: surface
            color: Tokens.color.darkYellow
            Surface {
                anchors.fill: parent
                screenInfo: surface.screen
                screenHeight: surface.height
            }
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
                Surface {
                    anchors.fill: parent
                    screenInfo: slot.modelData
                    screenHeight: preview.height
                }
            }
        }
    }

    // What every surface draws in front 0: the paper, the header, and whether it holds the cards.
    component Surface: Item {
        id: surf
        property var screenInfo: null                          // the screen (a QuickshellScreenInfo)
        readonly property string screenName: String(screenInfo?.name ?? "")
        property real screenHeight: 1080
        readonly property real s: screenHeight / 1080          // the game's size by this screen's height (FR-063)
        readonly property bool hasCard: screenName === Lock.cardScreen

        Text {
            x: Tokens.px(96, surf.s)
            y: Tokens.px(60, surf.s)
            text: Strings.lock.title + " " + Strings.lock.subtitle
            color: Tokens.color.darkGray
            font.family: Tokens.type.pageHeader.family
            font.pixelSize: Tokens.px(Tokens.type.pageHeader.size, surf.s)
            font.weight: Tokens.type.pageHeader.weight
        }
        Text {
            anchors.centerIn: parent
            text: `${Strings.lock.locked} · ${surf.screenName}${surf.hasCard ? " · " + Lock.card : ""}`
            color: Tokens.color.darkGray
            font.family: Tokens.type.subheader.family
            font.pixelSize: Tokens.px(Tokens.type.subheader.size, surf.s)
            font.weight: Tokens.type.subheader.weight
        }
    }
}
