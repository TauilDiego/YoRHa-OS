pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../ds"
import "../services"
import "../gallery" as G

// spec 021 (contracts/janelinha.md, research R2): the bar's popup card. Made only while a card is open or closing
// (LazyLoader: SC-011, nothing exists when closed; J4: born in ≤ 68 ms, so the layer is not kept made); one Overlay
// window per screen catches the clicks outside the card (they close it and never reach the app under them, J1), with
// the bar's strip left out of the input mask so the bar keeps its own clicks and hover (another trigger swaps, the
// same one closes, FR-019, FR-020). The card's screen takes the keyboard (Exclusive: Esc works without a click first,
// J1); the others take none, so the pointer is never held (FR-021). The Hyprland rule `yorha-bar-popup-noanim`
// (system/hypr/yorha-shell.lua) keeps the compositor's fade off this namespace (J4). Killing the shell takes the
// surfaces with it (layer-shell belongs to the process, FR-023).
// The card (BarPopupCard) draws itself, the stem and the triangles where Popups says, and runs the phases.
Scope {
    id: root

    property real barHeight: Settings.barHeight
    readonly property bool shown: Popups.kind !== ""
    // The card on Popups.screen (for the lab's popupfx).
    property var liveCard: null

    LazyLoader {
        active: root.shown

        Variants {
            model: Quickshell.screens

            PanelWindow {
                id: win

                required property var modelData
                screen: modelData
                readonly property bool here: modelData?.name === Popups.screen
                readonly property real dpr: Tokens.scaleOf(modelData?.name ?? "")
                // The bar's own scale at 100% (Hud.barS: the game's 47 px tab in 48.5% of the bar), times Interface
                // scale: the card's letters are the bar's and the menu's size (FR-016: 560 game px ≈ 392 px).
                readonly property real s: Math.round(Settings.barHeight * 0.485) / Tokens.space.tabH * Settings.uiScale

                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "yorha-bar-popup"
                WlrLayershell.keyboardFocus: here ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                // everything but the bar's strip takes the pointer
                mask: Region {
                    item: belowBar
                }

                Item {
                    id: belowBar
                    y: root.barHeight
                    width: win.width
                    height: Math.max(0, win.height - root.barHeight)
                }

                // a click outside the card closes it (and is not passed on)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: Popups.close()
                }

                Item {
                    id: keys
                    focus: win.here
                    Keys.onPressed: event => {
                        if (!Popups.interactive && event.key !== Qt.Key_Escape)
                            return;
                        if (card.keys(event)) {
                            event.accepted = true;
                            return;
                        }
                        if (event.key === Qt.Key_Escape)
                            Popups.close();
                        else if (event.key === Qt.Key_Tab)
                            Popups.step(1);
                        else if (event.key === Qt.Key_Backtab)
                            Popups.step(-1);
                        else
                            return;
                        event.accepted = true;
                    }
                }

                BarPopupCard {
                    id: card
                    anchors.fill: parent
                    here: win.here
                    s: win.s
                    dpr: win.dpr
                    barHeight: root.barHeight
                }

                function claim(): void {
                    if (!here)
                        return;
                    Popups.detail = () => card.detail();
                    root.liveCard = card;
                }
                Component.onCompleted: claim()
                onHereChanged: claim()
                Component.onDestruction: {
                    if (root.liveCard === card)
                        root.liveCard = null;
                }
            }
        }
    }

    // The card's gallery (T084): every phase, held still; `popupfx gallery`, Esc closes.
    property bool galleryOpen: false
    LazyLoader {
        active: root.galleryOpen
        G.PopupGallery {
            screen: Quickshell.screens.find(sc => sc.name === Compositor.focusedScreen) ?? Quickshell.screens[0]
            onCloseRequested: root.galleryOpen = false
        }
    }

    // Lab only (the J3 measure, the gallery's stills): hold the open card at one moment of a phase.
    //   freeze <open|swap|close|idle> <ms>   unfreeze   fakeUpdate <version> (an UPDATE sign without yorha installed)
    IpcHandler {
        target: "popupfx"
        function freeze(mode: string, ms: int): string {
            const c = root.liveCard;
            if (!c)
                return "error: no card open";
            c.freeze(mode, ms);
            return "ok";
        }
        function unfreeze(): string {
            root.liveCard?.unfreeze();
            return "ok";
        }
        function gallery(): string {
            root.galleryOpen = !root.galleryOpen;
            return root.galleryOpen ? "open" : "closed";
        }
        // Never on an installed shell: the real Updater answers there.
        function fakeUpdate(version: string): string {
            if (Updater.installed)
                return "error: installed with yorha";
            Updater.latest = version;
            Updater.available = version !== "";
            return "ok";
        }
    }
}
