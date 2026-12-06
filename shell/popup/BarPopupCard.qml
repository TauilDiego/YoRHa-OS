import QtQuick
import "../ds"
import "../ds/primitives"
import "../services"
import "../strings"
import "contents"

// spec 021 (contracts/janelinha.md): the card, the band (title, summary), the body with a ceiling, the footer with the
// shortcut to SYSTEM; the content comes from Popups.componentOf(kind) in a Loader.
// FRONT 0 SKELETON: drawn plain (paper, a dark band, no shadow, no scrolling, no animation); front B owns its look.
Rectangle {
    id: card

    property real s: 1
    property string kind: ""
    property real maxHeight: 600
    readonly property var content: loader.item

    readonly property string title: String(content?.title ?? "")
    readonly property string summary: String(content?.summary ?? "")
    readonly property var footer: content?.footer ?? null
    width: Tokens.px(content?.wide ?? Tokens.space.popupWide, s)
    height: Math.min(maxHeight, column.implicitHeight)
    color: Tokens.color.darkYellow
    clip: true

    Column {
        id: column
        width: card.width

        Rectangle {
            id: band
            visible: card.title !== ""
            width: parent.width
            height: visible ? Tokens.px(40, card.s) : 0
            color: Tokens.color.darkGray
            Label {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.px(14, card.s)
                anchors.verticalCenter: parent.verticalCenter
                s: card.s
                role: "small"
                color: Tokens.color.darkYellow
                text: card.title
            }
            Label {
                anchors.right: parent.right
                anchors.rightMargin: Tokens.px(14, card.s)
                anchors.verticalCenter: parent.verticalCenter
                s: card.s
                role: "small"
                color: Tokens.color.darkYellow
                text: card.summary
            }
        }
        Loader {
            id: loader
            width: parent.width
            sourceComponent: Popups.componentOf(card.kind)
            onLoaded: {
                const c = item as PopupContent;
                if (c)
                    c.s = Qt.binding(() => card.s);
            }
        }
        Item {
            width: parent.width
            height: card.footer ? Tokens.px(36, card.s) : 0
            visible: card.footer !== null
            Label {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.px(14, card.s)
                anchors.verticalCenter: parent.verticalCenter
                s: card.s
                role: "small"
                color: Tokens.color.darkGray
                text: String(card.footer?.label ?? "")
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Popups.openSystem(card.footer)
            }
        }
    }

    function detail(): var {
        const p = card.mapToItem(null, 0, 0);
        return {
            box: { x: Math.round(p.x), y: Math.round(p.y), w: Math.round(width), h: Math.round(height) },
            summary: summary,
            rows: Array.isArray(content?.rows) ? content.rows : [],
            list: content?.list ?? null,
            menu: content?.menu ?? null,
            loops: Array.isArray(content?.loops) ? content.loops : []
        };
    }
}
