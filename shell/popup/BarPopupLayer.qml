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
// the window begins under the bar's strip so the bar keeps its own clicks and hover (another trigger swaps, the
// same one closes, FR-019, FR-020). The card's screen takes the keyboard (Exclusive for 150 ms, then OnDemand: Esc works without a click first,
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

                // The window starts under the bar, so the bar keeps its own clicks and hover (not an input mask: with
                // the Exclusive moment below, Hyprland 0.56.2 hands a full-screen layer the bar's strip too). The top margin is whole logical px (layer shell) that land on whole physical px (J3): the
                // largest such value not over the bar's height (68 at 1 and at 1.25).
                readonly property int barTop: {
                    for (let m = Math.floor(root.barHeight); m > 0; m--)
                        if (Math.abs(m * dpr - Math.round(m * dpr)) < 0.001)
                            return m;
                    return 0;
                }
                anchors { top: true; bottom: true; left: true; right: true }
                margins.top: barTop
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "yorha-bar-popup"
                // The keyboard: Exclusive for a moment, then OnDemand. Exclusive takes the keyboard from the app below so
                // Esc works without a click first (J1), and OnDemand keeps it; but Hyprland 0.56.2 also gives an Exclusive
                // layer every click on every screen (U134, 06.12: the bar's triggers and the other screen's clicks went
                // nowhere; FR-021 says the pointer is never held), so Exclusive lasts only 150 ms after each opening or
                // swap. On 0.57 the two ways behave alike.
                WlrLayershell.keyboardFocus: !here ? WlrKeyboardFocus.None : grabbing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
                property bool grabbing: true
                Timer {
                    running: win.here && win.grabbing
                    interval: 150
                    onTriggered: win.grabbing = false
                }
                Connections {
                    target: Popups
                    function onSerialChanged(): void {
                        if (win.here)
                            win.grabbing = true;
                    }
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

                // the card keeps the screen's coordinates (its window begins `barTop` px down)
                BarPopupCard {
                    id: card
                    y: -win.barTop
                    width: win.width
                    height: win.height + win.barTop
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
                onHereChanged: {
                    grabbing = true;
                    claim();
                }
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
