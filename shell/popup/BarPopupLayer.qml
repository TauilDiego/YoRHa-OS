pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../ds"
import "../services"

// spec 021 (contracts/janelinha.md, research R2): the bar's popup card. Made only while a card is open (LazyLoader:
// SC-011, nothing exists when closed); one Overlay window per screen catches the clicks outside the card (they close
// it and never reach the app under them, J1), with the bar's strip left out of the input mask so the bar keeps its own
// clicks (another trigger swaps, the same one closes). The card's screen takes the keyboard (Exclusive: Esc works
// without a click first, J1).
// FRONT 0 SKELETON: the card opens and closes at once (no stem, no triangles, no cascade: front B), with the band and
// the content's Loader, so the contents (fronts C and D, spec 023) can be drawn and dumped.
Scope {
    id: root

    property real barHeight: Settings.barHeight
    readonly property bool shown: Popups.kind !== ""

    LazyLoader {
        active: root.shown

        Variants {
            model: Quickshell.screens

            PanelWindow {
                id: win

                required property var modelData
                screen: modelData
                readonly property bool here: modelData?.name === Popups.screen
                readonly property real s: Settings.barHeight / 68     // the bar's scale (front B: the card's own `s`)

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
                        const c = card.content;
                        if (c && typeof c.keys === "function" && c.keys(event)) {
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
                    visible: win.here
                    s: win.s
                    kind: Popups.kind
                    x: {
                        const a = Popups.anchor;
                        const m = Tokens.px(Tokens.space.popupMargin, win.s);
                        const cx = a ? a.x + a.w / 2 : win.width / 2;
                        return Math.round(Math.max(m, Math.min(win.width - width - m, cx - width / 2)));
                    }
                    y: Math.round(root.barHeight + Tokens.px(Tokens.space.popupGapBelow, win.s))
                    maxHeight: win.height - y - Tokens.px(Tokens.space.popupMargin, win.s)
                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        acceptedButtons: Qt.AllButtons     // clicks on the card stay on the card
                    }
                }

                Component.onCompleted: {
                    if (here)
                        Popups.detail = () => card.detail();
                }
                onHereChanged: if (here) Popups.detail = () => card.detail()
            }
        }
    }
}
