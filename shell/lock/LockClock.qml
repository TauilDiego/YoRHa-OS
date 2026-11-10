import QtQuick
import "../ds"
import "../services"
import "../strings"

// The clock column (spec 017 FR-008, FR-061, FR-064; the prototype's ".A .clockcol"): the time, the date
// and, under them, the mark ("YoRHa-Shell" and "SESSION LOCKED"), centered. Lock clock: big (122.88
// game px), small (61.44) or none (the mark stays). The time follows the clock, time zone changes
// included (edge case); under a fixture, the fixed time.
Column {
    id: root

    property real s: 1
    property string mode: "big"                  // big | small | none

    spacing: 0

    LockLabel {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.mode !== "none"
        s: root.s
        size: root.mode === "small" ? 61.44 : 122.88
        spacing: root.mode === "small" ? 2.88 : 5.76
        weight: Font.Medium
        tabular: true
        lineHeightMode: Text.FixedHeight
        lineHeight: Tokens.px(root.mode === "small" ? 61.44 : 122.88, root.s)
        text: Qt.formatDateTime(Clock.date, "HH:mm")
    }
    Item {
        implicitWidth: 1                         // a spacer, not a hairline (a Column skips a 0-wide item)
        height: Tokens.px(10.56, root.s)
        visible: root.mode !== "none"
    }
    LockLabel {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.mode !== "none"
        s: root.s
        size: 21.12
        spacing: 6.72
        weight: Font.Normal
        color: Tokens.color.mediumGray
        lineHeightMode: Text.FixedHeight
        lineHeight: Tokens.px(21.12 * 1.55, root.s)
        text: Clock.dateText
    }
    Item {
        implicitWidth: 1                         // a spacer, not a hairline (a Column skips a 0-wide item)
        height: Tokens.px(42, root.s)
    }
    LockLabel {
        anchors.horizontalCenter: parent.horizontalCenter
        s: root.s
        size: 30.72
        spacing: 9.6
        weight: Font.Bold
        text: Strings.lock.brand
    }
    Item {
        implicitWidth: 1                         // a spacer, not a hairline (a Column skips a 0-wide item)
        height: Tokens.px(5.76, root.s)
    }
    LockLabel {
        anchors.horizontalCenter: parent.horizontalCenter
        s: root.s
        size: 15.36
        spacing: 7.68
        weight: Font.Medium
        color: Tokens.color.mediumGray
        text: Strings.lock.locked
    }
}
