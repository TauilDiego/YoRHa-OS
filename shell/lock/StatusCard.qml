pragma ComponentBehavior: Bound

import QtQuick
import "../ds"
import "../services"
import "../strings"

// The Status card (spec 017 FR-009; the prototype's ".A .stat"), on the card's screen, left of the clock.
// Lock information "recommended": the battery (meter and %), the unread transmissions, the time it locked
// and the keyboard (only with more than one layout). "minimum": only the battery. "none": no card (the
// parent hides it). Without a battery its row isn't there. Never a notification's text, music, window
// titles, the network, the host name or a picture of the desktop.
LockCard {
    id: root

    property string info: "recommended"           // recommended | minimum
    readonly property bool full: info !== "minimum"
    readonly property var bat: Battery.bat
    readonly property var layouts: Compositor.keyboardLayouts ?? []
    readonly property var lockedAtParts: Strings.lock.lockedAt.split("%1")

    title: Strings.lock.status

    Row_ {
        visible: root.bat.available
        label: Strings.lock.battery
        value: `${Math.round(root.bat.value * 100)}%`
        meter: true
    }
    Row_ {
        visible: root.full
        label: Strings.lock.transmissions
        value: Strings.lock.unread.arg(NotifyStore.unread)
    }
    Row_ {
        visible: root.full && Lock.lockedAt !== ""
        label: root.lockedAtParts[0].trim()
        value: Lock.lockedAt
    }
    Row_ {
        visible: root.full && root.layouts.length > 1
        label: Strings.lock.keyboard
        value: root.layouts.map(l => String(l).toUpperCase()).join(" · ")
    }

    // A row: the label (secondary ink), the battery's meter when asked, the value (bold, tabular).
    component Row_: Item {
        id: row
        property string label
        property string value
        property bool meter: false
        width: parent?.width ?? 0
        height: visible ? Math.max(Tokens.px(30, root.s), valueText.implicitHeight) : 0

        LockLabel {
            anchors.verticalCenter: parent.verticalCenter
            s: root.s
            size: 19.2
            spacing: 1.2
            weight: Font.Normal
            color: Tokens.color.mediumGray
            text: row.label
        }
        Rectangle {
            visible: row.meter
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: valueText.left
            anchors.rightMargin: Tokens.px(14, root.s)
            width: Tokens.px(163, root.s)
            height: Tokens.px(11, root.s)
            color: Tokens.color.lightGray
            Rectangle {
                width: Math.round(parent.width * Math.max(0, Math.min(1, root.bat.value)))
                height: parent.height
                color: root.bat.critical ? Tokens.color.alert : Tokens.color.darkGray
            }
        }
        LockLabel {
            id: valueText
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            s: root.s
            size: 19.2
            spacing: 1.2
            weight: Font.DemiBold
            tabular: true
            text: row.value
        }
    }
}
