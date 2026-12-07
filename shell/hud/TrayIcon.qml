import QtQuick
import Quickshell
import "../ds"
import "../ds/base"
import "../ds/primitives"
import "../services"

// spec 021 (FR-026, FR-030, FR-031, FR-033, FR-034): one tray item on the bar or in the open drawer. A square of
// trayIconSize game px × s: the app's icon through AppIcon (Ink = the duotone shader, Original color = as it is, the
// Tray icons option), with a fixed sourceSize; an icon that does not load falls back to the game's square with the
// app's initial (FR-033). NeedsAttention gets a small `alert` square under it, never blinking (FR-030).
// Clicks (FR-026): left activate() (or the menu when the item is `onlyMenu`), right the menu (only with one), middle
// secondaryActivate(), the wheel scroll(). The tip is the TrayArea's, asked for after 500 ms still (FR-031): nothing here
// binds to the tooltip.
Item {
    id: root

    property var hud: null
    property string trayId: ""
    readonly property var entry: Tray.byId[trayId] ?? null
    readonly property real s: hud?.s ?? 1
    readonly property int size: Tokens.px(Tokens.space.trayIcon, s)
    // A theme icon that the theme does not have is never requested (the icon provider would warn on every load):
    // checked first with Quickshell.iconPath(name, true). An app's own theme path (`?path=`) and pixmaps are trusted.
    readonly property string resolved: {
        const u = String(entry?.icon ?? "");
        if (!u.startsWith("image://icon/") || u.includes("?path="))
            return u;
        const name = decodeURIComponent(u.slice(13).split("?")[0]);
        return name !== "" && Quickshell.iconPath(name, true) !== "" ? u : "";
    }
    readonly property bool broken: resolved === "" || probe.status === Image.Error
                                   || (probe.status === Image.Ready && probe.implicitWidth <= 0)
    // What is drawn, for `hud dump`: ink, color or fallback (the initial)
    readonly property string drawn: broken ? "fallback" : Tray.iconsInk ? "ink" : "color"
    readonly property string initial: String(entry?.title ?? trayId).trim().charAt(0).toUpperCase() || "?"

    onDrawnChanged: if (trayId !== "") Tray.noteDrawn(trayId, drawn)
    onTrayIdChanged: if (trayId !== "") Tray.noteDrawn(trayId, drawn)

    signal menuRequested(string id)              // right click (or left with onlyMenu)
    signal hoverChanged(string id, bool inside)  // the TrayArea's tip and the drawer's hold

    implicitWidth: size
    implicitHeight: size

    // Only to know whether the icon loads (a theme name that does not exist comes back empty or as an error).
    Image {
        id: probe
        visible: false
        source: root.resolved
        sourceSize: Qt.size(root.size, root.size)
        asynchronous: false
        cache: true
    }

    AppIcon {
        anchors.fill: parent
        visible: !root.broken
        s: root.s
        size: Tokens.space.trayIcon
        source: root.broken ? "" : root.resolved
        style: Tray.iconsInk ? "ink" : "color"
    }

    // FR-033: the game's square with the app's initial
    Rectangle {
        anchors.fill: parent
        visible: root.broken
        color: "transparent"
        border.width: Math.max(1, Tokens.px(2, root.s))
        border.color: root.hud ? root.hud.ink("ink") : Tokens.color.darkGray
        Label {
            anchors.centerIn: parent
            s: root.s
            tone: root.hud?.tone ?? 0
            role: "small"
            font.weight: Font.DemiBold
            font.variableAxes: ({ "wght": Font.DemiBold })
            text: root.initial
            color: root.hud ? root.hud.ink("ink") : Tokens.color.darkGray
        }
    }

    // FR-030: the attention mark, a small alert square under the icon
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height + Math.max(1, Tokens.px(3, root.s))
        width: Math.max(2, Tokens.px(6, root.s))
        height: width
        visible: root.entry?.status === "attention"
        color: root.hud ? root.hud.ink("alert") : Tokens.color.alert
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -Math.round(Tokens.px(Tokens.space.barIconGap, root.s) / 2)
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: root.hoverChanged(root.trayId, containsMouse)
        onClicked: mouse => {
            const e = root.entry;
            if (!e)
                return;
            if (mouse.button === Qt.MiddleButton)
                Tray.secondary(root.trayId);
            else if (mouse.button === Qt.RightButton) {
                if (e.hasMenu)
                    root.menuRequested(root.trayId);
            } else if (e.onlyMenu && e.hasMenu)
                root.menuRequested(root.trayId);
            else
                Tray.activate(root.trayId);
        }
        onWheel: wheel => {
            const d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            if (d !== 0)
                Tray.scroll(root.trayId, d);
        }
    }
}
