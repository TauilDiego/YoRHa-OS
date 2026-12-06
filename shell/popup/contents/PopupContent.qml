import QtQuick

// spec 021 (contracts/janelinha.md, "O conteúdo"): what the card reads from every content. A content is an Item with
// these members; this base gives the defaults.
Item {
    property real s: 1                           // the card's scale (set by BarPopupCard)
    property string title: ""                    // the band's title in capitals ("" = no band: the app's menu)
    property string summary: ""                  // the value at the band's right
    property var footer: null                    // { label, category, row } or null
    property int wide: 560                       // width in game px
    property var rows: []                        // [{ id, label, value, dimmed, reason }]
    property var list: null                      // { items, first, last, cut, cutBottom, busy } or null
    property var menu: null                      // traymenu: { state, depth }
    property var loops: []                       // loops kept alive while open (none in 021)
    property real maxBody: 600                   // the most the body may take, set by the card (under the band, over the footer)
    function keys(event: var): bool { return false; }
    function enter(): void {}
    function leave(): void {}
    width: parent ? parent.width : 0
    implicitHeight: 0
}
