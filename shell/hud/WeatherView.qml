pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../ds"
import "../ds/primitives"
import "../ds/base"
import "../services"
import "../strings"

// spec 021 (FR-049, FR-052, FR-053, FR-060; data-model "Clima"): the weather in the center block. A glyph in ink and the
// temperature ("23°C") in a box as wide as the widest value ("−88°F"), so the center never moves with the weather; a
// dash where the glyph goes with no location (locating, no-location) or no reading yet (no-data); the hollow square and
// the temperature in ink2 when the value is over 1 h old (stale). Nothing with Weather Off (the center keeps only the
// clock). Its width is the contract's weatherW: glyph + gap + the widest value, in the bar's `s`.
// The pointer resting 500 ms shows a tooltip (city, condition, time of the reading), born in a LazyLoader and gone
// when it hides (FR-073). A click on the dash opens SYSTEM › Top bar on City (or on Location, Automatic without a
// place); with a place, it opens DATE (Popups, FR-060).
Item {
    id: root

    property var hud: null
    readonly property real s: hud?.s ?? 1
    readonly property string wstate: Weather.state
    readonly property var reading: Weather.reading
    readonly property bool dash: wstate === "locating" || wstate === "no-location" || wstate === "no-data"
    readonly property bool stale: wstate === "stale"
    readonly property string tempText: reading ? `${reading.temp < 0 ? "−" + (-reading.temp) : reading.temp}°${reading.unit}` : ""

    readonly property int glyphSize: Tokens.px(24, s)
    readonly property int gap: Tokens.px(8, s)
    readonly property int boxW: Math.ceil(widest.implicitWidth)

    visible: wstate !== "off"
    implicitWidth: visible ? glyphSize + gap + boxW : 0
    implicitHeight: Math.max(glyphSize, temp.implicitHeight)
    width: implicitWidth
    height: implicitHeight

    readonly property color ink: hud ? hud.ink("ink") : Tokens.color.darkGray
    readonly property color ink2: hud ? hud.ink("ink2") : Tokens.color.mediumGray

    // The bar's texts for `hud dump` (spec 004 US6 contrast): role "weather".
    function texts(textBox: var): var {
        return visible && temp.visible && temp.text !== "" ? [textBox("weather", temp)] : [];
    }
    // The tooltip's lines (FR-049, FR-052, FR-053), read when it shows.
    function tipLines(): var {
        const W = Strings.weather, l = Weather.location, place = Weather.placeName(l);
        switch (wstate) {
        case "locating":
            return [W.locating];
        case "no-location":
            return [Weather.mode === "city" ? Strings.popup.setCity : W.locationNotFound];
        case "no-data":
            return place !== "" ? [place, W.noData] : [W.noData];
        case "ok":
        case "stale": {
            const cond = W.conditions[reading?.icon ?? ""] ?? "";
            const when = stale ? W.updatedAgo.arg(Weather.ageHours()) : Strings.popup.updated.arg(reading?.at ?? "");
            return [place, cond !== "" ? `${cond} · ${when}` : when].filter(x => x !== "");
        }
        }
        return [];
    }
    function activate(): void {
        tip.shown = false;
        if (wstate === "locating" || wstate === "no-location")
            Popups.openSystem({ category: "topbar", row: Weather.mode === "city" ? "city" : "location" });
        else
            Popups.toggle("date", "clock", hud?.monitorName ?? "", null);
    }

    // the widest value, measured once per font, scale and unit
    Label {
        id: widest
        visible: false
        s: root.s
        role: "headerButton"
        font.features: ({ "tnum": 1 })
        text: `−88°${Weather.units}`
    }

    WeatherGlyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.dash
        size: root.glyphSize
        icon: root.stale ? "stale" : (root.reading?.icon ?? "cloudy")
        color: root.stale ? root.ink2 : root.ink
    }
    // the dash: in the glyph's place, half its width
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(root.glyphSize / 4)
        visible: root.dash
        width: Math.round(root.glyphSize / 2)
        height: Tokens.line(3, root.s)
        color: root.ink2
    }
    Label {
        id: temp
        anchors.verticalCenter: parent.verticalCenter
        x: root.glyphSize + root.gap
        visible: !root.dash && text !== ""
        s: root.s
        tone: root.hud?.tone ?? 0
        role: "headerButton"
        font.features: ({ "tnum": 1 })
        color: root.stale ? root.ink2 : root.ink
        text: root.tempText
        HudPlate { hud: root.hud }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -Tokens.px(4, root.s)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activate()
        onContainsMouseChanged: {
            if (containsMouse) {
                tipTimer.restart();
                // Open on: Hover (FR-018): DATE, only where the click opens it
                if (root.wstate !== "locating" && root.wstate !== "no-location")
                    Popups.hoverEnter("date", "clock", root.hud?.monitorName ?? "", null);
            } else {
                tipTimer.stop();
                tip.shown = false;
                Popups.hoverLeave();
            }
        }
    }
    Timer {
        id: tipTimer
        interval: Tokens.motion.barTipDelay
        onTriggered: {
            tip.lines = root.tipLines();
            tip.shown = tip.lines.length > 0 && Popups.kind === "";
        }
    }
    Connections {
        target: Popups
        function onOpened(kind: string): void {
            tip.shown = false;
        }
    }

    QtObject {
        id: tip
        property bool shown: false
        property var lines: []
    }
    LazyLoader {
        active: tip.shown && root.visible
        PopupWindow {
            id: tipWindow
            readonly property int pad: Tokens.px(12, root.s)
            // through a var: qmllint doesn't resolve PopupWindow's grouped `anchor`
            readonly property var anc: anchor
            Binding { target: tipWindow.anc; property: "item"; value: root }
            Binding {
                target: tipWindow.anc
                property: "rect"
                value: Qt.rect(Math.round(root.width / 2 - tipWindow.implicitWidth / 2), root.height + Tokens.px(14, root.s), 1, 1)
            }
            implicitWidth: Math.ceil(tipRow.implicitWidth) + 2 * pad
            implicitHeight: Math.ceil(tipRow.implicitHeight) + 2 * pad
            color: "transparent"
            visible: true

            Rectangle {
                anchors.fill: parent
                color: Tokens.color.lightYellow
                border.width: Tokens.line(1, root.s)
                border.color: Tokens.color.darkGray
            }
            Row {
                id: tipRow
                x: tipWindow.pad
                y: tipWindow.pad
                spacing: Tokens.px(8, root.s)
                LoadingRing {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.wstate === "locating"
                    s: root.s
                    size: 20
                }
                Column {
                    id: column
                    spacing: Tokens.px(2, root.s)
                    Repeater {
                        model: tip.lines
                        Label {
                            required property string modelData
                            s: root.s
                            role: "small"
                            color: Tokens.color.darkGray
                            text: modelData
                        }
                    }
                }
            }
        }
    }
}
