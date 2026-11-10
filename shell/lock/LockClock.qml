import QtQuick
import "../ds"
import "../services"
import "../strings"

// The clock column (spec 017 FR-008, FR-061, FR-064; the prototype's ".A .clockcol"): the time, the date
// and, under them, the mark ("YoRHa-Shell" and "SESSION LOCKED"), centered. Lock clock: big (122.88
// game px), small (61.44) or none (the mark stays). The time follows the clock, time zone changes
// included (edge case); under a fixture, the fixed time.
// Every line is a CSS line box in the prototype (the clock's `line-height: 1`, the date's 1.55, the
// mark's 1.6 inherited from the page's body, `15px/1.6`) stacked with margins in normal flow: the tops
// below add those numbers up exactly as CSS does, and LockLine places each text in its box (see there:
// Qt's FixedHeight would leave the baseline at the ascent and the column ~0.22 em low).
Item {
    id: root

    property real s: 1
    property string mode: "big"                  // big | small | none

    readonly property bool hasClock: mode !== "none"
    readonly property real clockSize: mode === "small" ? 61.44 : 122.88
    // game px, from the column's top: .clk, .date (margin-top 10.56), .mark (margin-top 42), small (5.76)
    readonly property real dateTop: clockSize + 10.56
    readonly property real markTop: (hasClock ? dateTop + date.box : 0) + 42
    readonly property real lockedTop: markTop + brand.box + 5.76

    implicitWidth: Math.max(time.implicitWidth, date.implicitWidth, brand.implicitWidth, locked.implicitWidth)
    implicitHeight: Tokens.px(lockedTop + locked.box, s)

    LockLine {
        id: time
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.hasClock
        s: root.s
        size: root.clockSize
        spacing: root.mode === "small" ? 2.88 : 5.76
        weight: Font.Medium
        tabular: true
        lineHeight: 1
        boxTop: 0
        text: Qt.formatDateTime(Clock.date, "HH:mm")
    }
    LockLine {
        id: date
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.hasClock
        s: root.s
        size: 21.12
        spacing: 6.72
        weight: Font.Normal
        color: Tokens.color.mediumGray
        lineHeight: 1.55
        boxTop: root.dateTop
        text: Clock.dateText
    }
    LockLine {
        id: brand
        anchors.horizontalCenter: parent.horizontalCenter
        s: root.s
        size: 30.72
        spacing: 9.6
        weight: Font.Bold
        lineHeight: 1.6
        boxTop: root.markTop
        text: Strings.lock.brand
    }
    LockLine {
        id: locked
        anchors.horizontalCenter: parent.horizontalCenter
        s: root.s
        size: 15.36
        spacing: 7.68
        weight: Font.Medium
        color: Tokens.color.mediumGray
        lineHeight: 1.6
        boxTop: root.lockedTop
        text: Strings.lock.locked
    }
}
