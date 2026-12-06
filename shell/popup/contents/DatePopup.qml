pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../../ds"
import "../../ds/primitives"
import "../../ds/base"
import "../../services"
import "../../strings"

// spec 021, front B (FR-060, US9.1, US9.2): DATE, centered on the screen. The band: the day of the week and the date.
// The month (Monday first, today in an ink square), a rule, then the weather: today and the next 3 days (glyph, high,
// low), today's condition in words and the feeling temperature, and "Updated N h ago" when the reading is stale. With
// no location (City without a city, Automatic that never found one) the weather part is the row `Set your city ▸`,
// which opens SYSTEM › Top bar › City. Weather Off: the month only. The footer: the city ("by IP" from Automatic) and
// "updated HH:mm", opening SYSTEM › Top bar › Location. Browsing months and events is the calendar feature's.
// The forecast glyphs are front D's hud/WeatherGlyph.qml (properties `icon` and `s`), loaded when the file exists;
// without it the day shows its condition's first letters.
PopupContent {
    id: root

    readonly property date now: Clock.date
    readonly property var en: Qt.locale("en_US")
    readonly property string weekday: en.dayName(now.getDay(), Locale.LongFormat).toUpperCase()

    readonly property string wstate: Weather.state
    readonly property var reading: Weather.reading
    readonly property var place: Weather.location
    readonly property bool hasWeather: (wstate === "ok" || wstate === "stale") && reading !== null
    readonly property bool noPlace: wstate === "no-location" || wstate === "locating"
    readonly property bool cityRow: noPlace && wstate !== "off"

    title: weekday
    summary: Clock.dateText
    footer: hasWeather && place ? ({
        label: [String(place.name ?? ""), place.mode === "auto" ? Strings.popup.byIp : "",
                reading.at ? Strings.popup.updated.arg(reading.at) : ""].filter(x => x !== "").join(" · "),
        category: "topbar", row: "location"
    }) : null

    // --- the month (Monday first) ---
    readonly property int year: now.getFullYear()
    readonly property int month: now.getMonth()
    readonly property int today: now.getDate()
    readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7      // blanks before the 1st
    readonly property int days: new Date(year, month + 1, 0).getDate()
    readonly property int weeks: Math.ceil((lead + days) / 7)

    readonly property int pad: Tokens.px(22, s)
    readonly property int cellW: Tokens.px(66, s)
    readonly property int cellH: Tokens.px(40, s)
    readonly property int gridX: Math.round((width - 7 * cellW) / 2)

    rows: {
        const out = [{ id: "month", label: en.monthName(month, Locale.LongFormat), value: String(today), dimmed: false, reason: "" }];
        if (cityRow)
            out.push({ id: "set-city", label: Strings.popup.setCity, value: "", dimmed: false, reason: "" });
        else if (hasWeather)
            reading.daily.forEach((d, i) => out.push({ id: `day-${i}`, label: dayLabel(i), value: `${d.max}° ${d.min}°`, dimmed: false, reason: Weather.iconOf(d.code, true) }));
        if (hasWeather)
            out.push({ id: "now", label: conditionText, value: Strings.popup.feels.arg(`${reading.feels}°`), dimmed: wstate === "stale", reason: wstate });
        return out;
    }
    readonly property string conditionText: hasWeather ? String(Strings.weather.conditions[reading.icon] ?? reading.icon) : ""
    function dayLabel(i: int): string {
        const d = new Date(year, month, today + i);
        return Strings.popup.weekdays[(d.getDay() + 6) % 7];
    }
    readonly property real staleHours: {
        if (wstate !== "stale" || !reading?.at)
            return 0;
        const m = /^(\d+):(\d+)$/.exec(String(reading.at));
        if (!m)
            return 1;
        const at = new Date(now);
        at.setHours(Number(m[1]), Number(m[2]), 0, 0);
        let h = (now - at) / 3600000;
        if (h < 0)
            h += 24;
        return Math.max(1, Math.floor(h));
    }

    function keys(event: var): bool {
        if (cityRow && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
            Popups.openSystem({ category: "topbar", row: "city" });
            return true;
        }
        return false;
    }

    implicitHeight: column.y + column.implicitHeight + pad

    // front D's glyph, when it is there
    readonly property url glyphUrl: Qt.resolvedUrl("../../hud/WeatherGlyph.qml")
    // front D's glyph is a type this file doesn't know: its properties are set by name, when it has them
    function give(o: var, k: string, v: var): void {
        if (o && k in o)
            o[k] = v;
    }
    property bool glyphExists: false
    readonly property bool glyphMissing: !glyphExists
    FileView {
        path: String(root.glyphUrl).replace(/^file:\/\//, "")
        blockLoading: true
        printErrors: false
        onLoaded: root.glyphExists = true
    }

    Column {
        id: column
        y: root.pad
        width: parent.width
        spacing: Tokens.px(10, root.s)

        Label {
            x: root.gridX
            s: root.s
            role: "small"
            color: Tokens.color.mediumGray
            text: `${root.en.monthName(root.month, Locale.LongFormat).toUpperCase()} ${root.year}`
        }
        // weekday names
        Row {
            x: root.gridX
            Repeater {
                model: 7
                Item {
                    id: wd
                    required property int index
                    width: root.cellW
                    height: Tokens.px(26, root.s)
                    Label {
                        anchors.centerIn: parent
                        s: root.s
                        role: "small"
                        color: wd.index >= 5 ? Tokens.color.mediumGray : Tokens.color.darkGray
                        text: Strings.popup.weekdays[wd.index]
                    }
                }
            }
        }
        Grid {
            x: root.gridX
            columns: 7
            Repeater {
                model: root.weeks * 7
                Item {
                    id: cell
                    required property int index
                    readonly property int day: index - root.lead + 1
                    readonly property bool inMonth: day >= 1 && day <= root.days
                    readonly property bool isToday: day === root.today
                    width: root.cellW
                    height: root.cellH
                    Rectangle {
                        anchors.centerIn: parent
                        width: Tokens.px(40, root.s)
                        height: width
                        visible: cell.inMonth && cell.isToday
                        color: Tokens.color.darkGray
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: cell.inMonth
                        s: root.s
                        role: "standard"
                        font.features: ({ "tnum": 1 })
                        color: cell.isToday ? Tokens.color.lightYellow : Tokens.color.darkGray
                        text: String(cell.day)
                    }
                }
            }
        }

        // the weather part
        Item {
            width: parent.width
            height: weatherPart.visible ? ruleBox.height : 0
            visible: weatherPart.visible
            Rule {
                id: ruleBox
                x: root.pad
                width: parent.width - 2 * root.pad
                s: root.s
                color: Tokens.color.darkGray
            }
        }
        Column {
            id: weatherPart
            width: parent.width
            visible: root.wstate !== "off"
            spacing: Tokens.px(8, root.s)

            // no location: one row to set it
            ListItem {
                id: setCity
                visible: root.cityRow
                x: root.pad + setCity.selectorRoom
                width: parent.width - 2 * root.pad - setCity.selectorRoom
                s: root.s
                variant: "plain"
                text: Strings.popup.setCity
                trailing: "▸"
                state: "hovered"
                onClicked: Popups.openSystem({ category: "topbar", row: "city" })
            }
            Label {
                visible: !root.cityRow && !root.hasWeather
                x: root.pad
                s: root.s
                role: "small"
                color: Tokens.color.mediumGray
                text: root.wstate === "locating" ? Strings.weather.locating : Strings.weather.noData
            }
            // today and the next 3 days
            Row {
                visible: root.hasWeather
                x: root.pad
                Repeater {
                    model: root.hasWeather ? root.reading.daily : []
                    Item {
                        id: day
                        required property var modelData
                        required property int index
                        width: Math.floor((root.width - 2 * root.pad) / 4)
                        height: dayCol.implicitHeight
                        Column {
                            id: dayCol
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Tokens.px(4, root.s)
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                s: root.s
                                role: "small"
                                color: day.index === 0 ? Tokens.color.darkGray : Tokens.color.mediumGray
                                text: root.dayLabel(day.index)
                            }
                            Item {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Tokens.px(34, root.s)
                                height: width
                                Loader {
                                    id: glyph
                                    anchors.centerIn: parent
                                    source: root.glyphExists ? root.glyphUrl : ""
                                    onLoaded: {
                                        root.give(item, "icon", Weather.iconOf(day.modelData.code, true));
                                        root.give(item, "s", root.s);
                                    }
                                }
                                Label {
                                    anchors.centerIn: parent
                                    visible: root.glyphMissing
                                    s: root.s
                                    role: "small"
                                    color: Tokens.color.darkGray
                                    text: String(Strings.weather.conditions[Weather.iconOf(day.modelData.code, true)] ?? "").slice(0, 3).toUpperCase()
                                }
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                s: root.s
                                role: "standard"
                                font.features: ({ "tnum": 1 })
                                color: Tokens.color.darkGray
                                text: `${day.modelData.max}° ${day.modelData.min}°`
                            }
                        }
                    }
                }
            }
            Label {
                visible: root.hasWeather
                x: root.pad
                width: root.width - 2 * root.pad
                elide: Text.ElideRight
                s: root.s
                role: "small"
                color: root.wstate === "stale" ? Tokens.color.mediumGray : Tokens.color.darkGray
                text: root.hasWeather ? `${root.conditionText}, ${root.reading.temp}°${root.reading.unit} · ${Strings.popup.feels.arg(`${root.reading.feels}°`)}` : ""
            }
            // a stale reading says how old it is (FR-053, US9.2)
            Label {
                visible: root.hasWeather && root.wstate === "stale"
                x: root.pad
                s: root.s
                role: "small"
                color: Tokens.color.mediumGray
                text: Strings.weather.updatedAgo.arg(root.staleHours)
            }
        }
    }
}
