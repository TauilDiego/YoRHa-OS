import QtQuick
import "../ds"

// One line of lock-screen text in a CSS line box (the prototype's clock column): CSS lays a single line
// out as a box of exactly its `line-height` L with the font's content area (ascent + descent) centered
// in it, so the baseline sits at (L + ascent - descent) / 2 from the box's top, whatever L is. Qt's Text
// has no such model: with `lineHeightMode: Text.FixedHeight` a single line keeps its baseline at the
// font's ascent and the item comes out taller than L (M PLUS 1's hhea ascent + descent is 1.448 em, so a
// `line-height: 1` clock sat ~0.22 em low and pushed everything under it down). Here the baseline is
// placed from the font's own metrics (FontMetrics: the same hhea numbers Chrome uses for this font, which
// has no USE_TYPO_METRICS), so the rule holds for any size (Lock clock big or small) and any line height.
// `boxTop` is the box's top in the parent, in game px as CSS adds them up (unrounded): the text's place is
// rounded once, so the parts of a column don't pile up rounding errors. A text the prototype centers in
// a flex row (the cards, the key bar) lands on the same center either way and uses LockLabel.
Item {
    id: root

    property real s: 1
    property real size: 19.2
    property real spacing: 0
    property int weight: Font.Medium
    property bool tabular: false
    property real lineHeight: 1                 // the CSS line-height, a multiple of the font size
    property real boxTop: 0                     // the line box's top, game px
    readonly property real box: size * lineHeight   // the line box's height, game px
    property alias color: label.color
    property alias text: label.text

    implicitWidth: label.implicitWidth
    implicitHeight: label.y + label.implicitHeight

    LockLabel {
        id: label
        s: root.s
        size: root.size
        spacing: root.spacing
        weight: root.weight
        tabular: root.tabular
        // the baseline at CSS's place in the box, minus where the Text keeps it (its first line's ascent)
        y: Math.round((root.boxTop + root.box / 2) * root.s + (metrics.ascent - metrics.descent) / 2 - baselineOffset)
    }
    FontMetrics {
        id: metrics
        font: label.font
    }
}
