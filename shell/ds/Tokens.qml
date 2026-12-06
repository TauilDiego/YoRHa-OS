pragma Singleton

import QtQuick
import Quickshell

// Design tokens: the single source of every value in docs/design-system.md.
// Sizes are the game's pixels at 1080p; components multiply them by their surface factor `s`.
// Values from "NieR: Automata - UI" by tyleo (CC BY 4.0), adapted for the desktop.
Singleton {
    id: root

    // --- color (FR-001) -----------------------------------------------------------------
    readonly property Colors color: Colors {}
    component Colors: QtObject {
        readonly property color darkGray: "#4E4B42"      // ink
        readonly property color mediumGray: "#676458"    // secondary ink
        readonly property color lightGray: "#B1AB93"     // resting tab/button, meter track
        readonly property color darkYellow: "#C9C5AB"    // paper
        readonly property color lightYellow: "#D7D1B3"   // card body, inverted text
        readonly property color boxShadow: Qt.rgba(0x7C / 255, 0x7E / 255, 0x6C / 255, 0.69)
        readonly property color textShadow: Qt.rgba(0x7E / 255, 0x7E / 255, 0x74 / 255, 0.57)
        readonly property color alert: "#8F3A30"         // critical states only
        // spec 003: ink over the rest of the monitor behind a pop-up (≈55%, never blurred)
        readonly property color dim: Qt.rgba(0x14 / 255, 0x13 / 255, 0x10 / 255, 0.55)
    }

    // --- typography (FR-008a) -------------------------------------------------------------
    FontLoader {
        id: mplus
        source: Qt.resolvedUrl("../assets/fonts/MPLUS1[wght].ttf")
    }

    // The game's fonts are used when the owner has them installed; never shipped.
    readonly property string originalBody: findFamily(/rodin/i)
    readonly property string originalTitle: findFamily(/helvetica now micro/i)
    readonly property string bodyFamily: originalBody || mplus.name || "M PLUS 1"
    readonly property string titleFamily: originalTitle || mplus.name || "M PLUS 1"

    function findFamily(re) {
        const all = Qt.fontFamilies();
        for (let i = 0; i < all.length; i++)
            if (re.test(all[i]))
                return all[i];
        return "";
    }

    // One text style: family, size, line height, weight, letter spacing (game px).
    component TextStyle: QtObject {
        property string family
        property real size
        property real lineHeight
        property int weight
        property real letterSpacing
    }

    readonly property Types type: Types {
        body: root.bodyFamily
        title: root.titleFamily
    }
    component Types: QtObject {
        id: types
        property string body
        property string title
        readonly property TextStyle pageHeader: TextStyle { family: types.title; size: 55; lineHeight: 42; weight: Font.Bold; letterSpacing: 3 }
        readonly property TextStyle subheader: TextStyle { family: types.body; size: 27; lineHeight: 27; weight: Font.DemiBold; letterSpacing: 3 }
        readonly property TextStyle headerButton: TextStyle { family: types.body; size: 27; lineHeight: 27; weight: Font.DemiBold; letterSpacing: 3 }
        readonly property TextStyle listButton: TextStyle { family: types.body; size: 27; lineHeight: 27; weight: Font.Medium; letterSpacing: 0 }
        readonly property TextStyle cardHeader: TextStyle { family: types.body; size: 27; lineHeight: 27; weight: Font.Medium; letterSpacing: 2 }
        readonly property TextStyle standard: TextStyle { family: types.body; size: 23; lineHeight: 23; weight: Font.DemiBold; letterSpacing: 1 }
        readonly property TextStyle small: TextStyle { family: types.body; size: 18; lineHeight: 18; weight: Font.Medium; letterSpacing: 2 }
        readonly property TextStyle button: TextStyle { family: types.body; size: 16; lineHeight: 16; weight: Font.DemiBold; letterSpacing: 0 }
        // --- spec 008: the band's text (transmissions, the critical band, the OSD), from the mockup
        readonly property TextStyle bandWho: TextStyle { family: types.body; size: 17; lineHeight: 17; weight: Font.DemiBold; letterSpacing: 2 }
        readonly property TextStyle bandTitle: TextStyle { family: types.body; size: 23; lineHeight: 30; weight: Font.DemiBold; letterSpacing: 0.5 }
        readonly property TextStyle bandBody: TextStyle { family: types.body; size: 19; lineHeight: 28.5; weight: Font.Medium; letterSpacing: 0.5 }
        readonly property TextStyle bandTime: TextStyle { family: types.body; size: 16; lineHeight: 16; weight: Font.Medium; letterSpacing: 1.5 }
        readonly property TextStyle bandAction: TextStyle { family: types.body; size: 16; lineHeight: 16; weight: Font.DemiBold; letterSpacing: 1 }
        readonly property TextStyle bandTag: TextStyle { family: types.body; size: 13; lineHeight: 13; weight: Font.DemiBold; letterSpacing: 2 }
        readonly property TextStyle bandMore: TextStyle { family: types.body; size: 15; lineHeight: 15; weight: Font.Medium; letterSpacing: 2 }
        readonly property TextStyle critWho: TextStyle { family: types.body; size: 20; lineHeight: 20; weight: Font.DemiBold; letterSpacing: 2 }
        readonly property TextStyle critTitle: TextStyle { family: types.body; size: 30; lineHeight: 39; weight: Font.DemiBold; letterSpacing: 0.5 }
        readonly property TextStyle critBody: TextStyle { family: types.body; size: 23; lineHeight: 34.5; weight: Font.Medium; letterSpacing: 0.5 }
        readonly property TextStyle osdLabel: TextStyle { family: types.body; size: 20; lineHeight: 20; weight: Font.DemiBold; letterSpacing: 3 }
        readonly property TextStyle osdValue: TextStyle { family: types.body; size: 23; lineHeight: 23; weight: Font.Medium; letterSpacing: 1 }
        // --- end spec 008
    }

    // --- shadows ----------------------------------------------------------------------------
    // Always offset down-right and hard-edged; only `soft` blurs.
    readonly property Shadows shadow: Shadows {}
    component Shadows: QtObject {
        readonly property real textRatio: 0.15            // title shadow offset = 15% of text size (FR-006)
        readonly property real boxX: 3
        readonly property real boxY: 3
        readonly property real softX: 3
        readonly property real softY: 3
        readonly property real softBlur: 4
        readonly property color softColor: Qt.rgba(0, 0, 0, 0.425)
        // spec 003: the pop-up panel's hard shadow (ink, over the dimmed desktop)
        readonly property real popup: 6
    }

    // --- spacing and sizes (game px at 1080p) ------------------------------------------------
    readonly property Spaces space: Spaces {}
    component Spaces: QtObject {
        readonly property real buttonMargin: 10
        readonly property real pageMarginH: 62
        readonly property real pageMarginV: 39
        readonly property real topPageBodyMargin: 31
        readonly property real bottomPageBodyMargin: 22
        readonly property real tabH: 47
        readonly property real tabW: 214
        readonly property real tabIconGap: 7
        // spec 021 (front 0; measured by probe G, specs/021-bandeja-e-midia/sondagem.md): the bar's new pieces
        readonly property real trayIcon: 24              // trayIconSize: a tray item's square
        readonly property real statusIcon: 24            // a status icon's box (the 16 × 16 glyph grid drawn in it)
        readonly property real barIconGap: 9             // between icons (tray and status)
        readonly property real trayArrowW: 11            // the drawer's arrow (the values' triangle)
        readonly property real trayArrowH: 16
        readonly property real barBlockGap: 26           // between the bar's blocks and pieces (18 logical at s 0.7)
        readonly property real popupWide: 560            // the popup card's default width
        readonly property real popupGapBelow: 9          // card top below the bar (6 logical)
        readonly property real popupMargin: 14           // pushed inside the screen (10 logical)
        readonly property real square: 22
        readonly property real meterW: 163
        readonly property real meterH: 11
        readonly property real listItemH: 48
        readonly property real listItemGap: 12
        readonly property real railGap: 5                  // rails above/below the selected item
        readonly property real rail: 2
        readonly property real rule: 2
        readonly property real cardW: 538
        readonly property real cardH: 578
        readonly property real cardBodyMarginH: 22
        readonly property real cardBodyGap: 15
        // selector: kite + two small squares at its tip
        readonly property real selectorW: 32
        readonly property real selectorH: 14
        readonly property real selectorHole: 6
        readonly property real selectorDot: 5
        readonly property real selectorDotOffset: 10      // dot centers at ±10 from the axis
        readonly property real selectorGap: 7             // dots → item
        // spec 003: settings pop-up. The panel is drawn in a 1612×908 game-px frame (84% of
        // 1920×1080) and scaled to popupShare of the monitor.
        readonly property real popupShare: 0.84
        readonly property real popupW: 1612
        readonly property real popupH: 908
        readonly property real settingsCatsW: 300
        readonly property real settingsOptsW: 600
        readonly property real settingsCardW: 440
        readonly property real stepperValueW: 190          // text between ◂ and ▸
        readonly property real toggleValueW: 100           // the same, for a toggle (ON / OFF)
        readonly property real sliderW: 220                // editable meter's track
        // --- spec 004: the wallpaper picker's list + preview + options layout (PickerLayout), in
        // the same 1612×908 frame: list at x 48, preview card at 560, Options card at 1160
        readonly property real pickerListW: 380            // list items (after the strips and the kite)
        readonly property real pickerPreviewW: 560
        readonly property real pickerOptionsW: 404
        readonly property real pickerMediaW: 512           // the live preview inside its card
        readonly property real pickerMediaH: 288
        readonly property real pickerOptionScale: 0.815    // option rows' text and values (22/27 px), to fit the card
        // --- end spec 004
        // --- spec 007: the pause menu, the popup frame with tabs (research R12), same frame
        readonly property real pauseTabsY: 26              // the tab bar
        readonly property real pauseRuleY: 83              // its dotted rule (tabH + 10)
        readonly property real pauseTitleY: 127            // the tab's title, with the date and time
        readonly property real pauseHRuleY: 189            // the plain rule under the title
        readonly property real pauseBodyY: 221             // the tab's body starts here
        readonly property real confirmW: 760               // the confirmation dialog's card
        readonly property real confirmRowsW: 420           // its two option rows
        readonly property real appIconSize: 160            // an app's icon in the APPS preview
        readonly property real mapW: 512                   // the workspace map's area
        readonly property real mapH: 288
        readonly property real statusMeterW: 150           // the status card's meter
        readonly property real statusBox: 22               // the status card's empty squares
        // --- end spec 007
    }

    // --- motion -----------------------------------------------------------------------------
    readonly property Motions motion: Motions {
        instant: root.instant
    }
    component Motions: QtObject {
        property bool instant: false
        readonly property int highlight: 150               // ink sweep (FR-004), calibrate later
        readonly property int touch: 160                   // selected tab's stem down to the rule
        readonly property int untouch: 120                 // the stem back up, when deselected
        readonly property int blink: 240                   // selector blink on move, total (FR-005)
        readonly property int meter: 250                   // meter value change
        // spec 003
        readonly property int popupFade: 150               // pop-up opening fade; closing is instant
        readonly property int actionBusy: 2000             // an action's "in progress" note

        // --- spec 013: the game's menu motion (research R1), approved in the prototype. Every
        // duration below is 0 with Tokens.instant (Reduce motion, fixtures); the rates, distances
        // and ratios stay, and their users skip the effect when instant (FR-016).
        // Selection (FR-001): the ink sweeps in (OutQuart); the row losing it folds back (InOutQuad).
        readonly property int selectIn: instant ? 0 : 400
        readonly property int selectOut: instant ? 0 : 200
        // Pulse on the live row and the open tab (FR-002): a trapezoid of light over the ink band,
        // rise, top, fall, then rest until the period ends.
        readonly property int pulse: instant ? 0 : 1333
        readonly property int pulseRise: instant ? 0 : 350
        readonly property int pulseTop: instant ? 0 : 83
        readonly property int pulseFall: instant ? 0 : 317
        readonly property real pulseLight: 0.32
        // Title (FR-004): out, empty, then typed at titleCps with a random tip letter.
        readonly property int titleOut: instant ? 0 : 100
        readonly property int titleGap: instant ? 0 : 200
        readonly property real titleCps: 20
        // Cascade (FR-005): one row every cascadeStep, labels typed at labelCps (the selected
        // one at titleCps).
        readonly property int cascadeStep: instant ? 0 : 33
        readonly property real labelCps: 28
        // Tab change (FR-006): the body out, empty, then mounted again.
        readonly property int tabOut: instant ? 0 : 133
        readonly property int tabGap: instant ? 0 : 67
        // Footer (FR-007): fade with blur, and a slide from the left.
        readonly property int footFade: instant ? 0 : 130
        readonly property int footSlide: instant ? 0 : 300
        readonly property real footDx: 20
        // Level change (FR-008): a sublist staggered in; the row left behind stretches and fades.
        readonly property int levelStep: instant ? 0 : 34
        readonly property int levelIn: instant ? 0 : 170
        readonly property real levelDx: 10
        readonly property int leave: instant ? 0 : 120
        readonly property real leaveStretch: 2.1
        // Open and close (FR-009): the grid, then the triangles (240×120 game px, 30% through a
        // dark frame); closing runs the triangles backwards.
        readonly property int openGrid: instant ? 0 : 100
        readonly property int openTris: instant ? 0 : 300
        readonly property int closeTris: instant ? 0 : 230
        readonly property real triW: 240
        readonly property real triH: 120
        readonly property real triDark: 0.3
        // Dialog (FR-010): the menu dims to dialogTo.
        readonly property int dialogDim: instant ? 0 : 170
        readonly property real dialogTo: 0.8
        // Text that does not fit (FR-012): hold, scroll, hold, back.
        readonly property real marqueeSpeed: 60            // game px per second
        readonly property int marqueeHold: 1000
        // spec 013, front A: the prototype's smaller numbers (lab/mockups/menus-jogo, E1–E10).
        readonly property int pulseDelay: instant ? 0 : 150    // the pulse starts once the row settles
        readonly property int cascadeWipe: instant ? 0 : 130   // a row wipes in from the left (OutQuart)
        readonly property int cascadeType: instant ? 0 : 60    // and its label starts typing after it
        readonly property int leaveOthers: instant ? 0 : 70    // the other rows fade as one leaves
        readonly property int kiteIn: instant ? 0 : 200        // the kite's entry while a menu assembles
        readonly property real kiteDx: 25
        readonly property int openDim: instant ? 0 : 400       // the ink around the panel, opening
        readonly property int dialogFirst: instant ? 0 : 33    // the dialog's title band alone (a frame)
        // spec 021 (front 0, plan "O desenho"): the popup card hung from the bar, and the tray drawer.
        readonly property int popupStemIn: instant ? 0 : 160   // the trigger's plate and stem down
        readonly property int popupStemOut: instant ? 0 : 120  // and up, closing
        readonly property int popupSlide: instant ? 0 : 150    // the frame slides/resizes on a swap (OutCubic)
        readonly property real popupTriHalfW: 120              // Popup triangles: Half (game px); Menu size = triW × triH
        readonly property real popupTriHalfH: 60
        readonly property int popupHoverOpen: 250              // Open on Hover: still this long opens
        readonly property int popupHoverClose: 500             // and this long outside closes
        readonly property int drawerHover: 150                 // the pointer on the arrow this long opens the drawer
        readonly property int drawerOpen: instant ? 0 : 200
        readonly property int drawerStagger: instant ? 0 : 33  // between icons entering
        readonly property int drawerGrace: 300                 // after the pointer leaves, before it folds
        readonly property int drawerClose: instant ? 0 : 135
        readonly property int barTipDelay: 500                 // tooltips of the status and tray icons
        readonly property int dialogIn: instant ? 0 : 120      // then its card and body fade in
        readonly property int dialogOut: instant ? 0 : 80      // closing: the card blurs out
        // The assembly after the triangles (E1): ms from their end to each part's start.
        readonly property int buildRules: 230                  // the rules draw themselves (duration)
        readonly property int buildStrips: 330                 // the tab bar's strips (fade of buildFade)
        readonly property int buildTabs: 370                   // the tabs, cascadeStep apart
        readonly property int buildFade: 70
        readonly property int buildTitle: 500                  // the title types, the clock fades in
        readonly property int buildBody: 560                   // the cards fade in, the rows cascade
        readonly property int buildBodyFade: 90
        readonly property int buildFoot: 620                   // the footer slides in
        // spec 018 (FR-066): the DISPLAYS map's cards, ghost and brackets move over map (ease-out);
        // their text fades within the same time. 0 with Reduce motion and fixtures (FR-068).
        readonly property int map: instant ? 0 : 280
        readonly property int buildKite: 670                   // the kite comes in
        readonly property int buildEnd: 1400                   // the assembly is over
        // What a pop-up's owner waits for before unloading it: the leaving row, then the triangles.
        readonly property int popupClose: leave + closeTris
    }
    // spec 013, front A (FR-002): the pulse's light at `t` ms into its cycle, 0–1 (the trapezoid).
    function pulseAt(t: real): real {
        const m = motion;
        if (t < m.pulseRise)
            return t / Math.max(1, m.pulseRise);
        if (t < m.pulseRise + m.pulseTop)
            return 1;
        if (t < m.pulseRise + m.pulseTop + m.pulseFall)
            return 1 - (t - m.pulseRise - m.pulseTop) / Math.max(1, m.pulseFall);
        return 0;
    }
    // Set by shell.qml while fixtures are active, so screenshots are pixel-identical (SC-002).
    property bool frozen: false
    // spec 003: reduced motion (set by shell.qml from Settings.reduceMotion). Fades and the
    // selector blink become instant, as they do while frozen.
    property bool reduced: false
    readonly property bool instant: frozen || reduced

    // --- vignette (FR-002a), measured in the game's menus (design-system §6): ink over the paper
    // on a circle of half the screen's diagonal; clear in the middle (the top and bottom centers
    // stay paper), #A6A18D at the side edges, #8C8978 in the corners.
    readonly property Vignettes vignette: Vignettes {}
    component Vignettes: QtObject {
        readonly property real start: 0.55                 // fractions of half the diagonal
        readonly property real edgeAt: 0.87                // a 16:9 screen's side edges
        readonly property real edgeAlpha: 0.29
        readonly property real cornerAlpha: 0.50
    }

    // Fractional scale per monitor name, set by shell.qml from the compositor adapter.
    property var monitorScales: ({})
    function scaleOf(monitorName: string): real {
        return monitorScales[monitorName] ?? 1;
    }
    // Snap a logical coordinate to the physical pixel grid of a `dpr` display.
    function snap(v: real, dpr: real): real {
        return Math.round(v * dpr) / dpr;
    }
    // A hairline `v` logical px thick, as a whole number of physical pixels (≥ 1), in logical px.
    function hair(v: real, dpr: real): real {
        return Math.max(1, Math.round(v * dpr)) / dpr;
    }

    // A vector hairline: `v` logical px drawn as ceil(v × dpr) whole physical pixels, in logical px
    // (1 → 1 px at scale 1, 2 px at 1.25–2). Thinner than that, a fractional scale either drops it
    // to 1 physical px (gone once the screen is downscaled) or blurs it. Snap its position too.
    function vline(v: real, dpr: real): real {
        return Math.max(1, Math.ceil(v * dpr - 1e-6)) / dpr;
    }

    // --- helpers ----------------------------------------------------------------------------
    // Hairlines: whole pixels, never thinner than 1 (FR-002, SC-008).
    function line(v: real, s: real): int {
        return Math.max(1, Math.round(v * s));
    }
    // Any other length, rounded to whole logical pixels.
    function px(v: real, s: real): int {
        return Math.round(v * s);
    }

    // --- spec 004: wallpaper ---------------------------------------------------------------------
    // A scene's paper colors live in its JSON (shell/wallpaper/scenes/); these are what the scene,
    // the paper filter and the transitions draw themselves (values from the approved mockup).
    readonly property Wallpapers wallpaper: Wallpapers {}
    component Wallpapers: QtObject {
        readonly property color darkLine: "#96948C"        // dark scene: arcs and beams (× lineAlpha)
        readonly property color darkVignette: "#000000"    // dark scene: the vignette darkens to black
        readonly property real ruleAlpha: 0.9              // dotted rules over the paper
        readonly property real darkRuleAlpha: 0.55         // dotted rules (darkLine) over the dark paper
        readonly property color dotWeave: Qt.rgba(1, 1, 1, 0.07)   // dark scene: a 1 px dot every 4 px
        readonly property color glint: "#E6E1C8"           // camouflage: the front's flash, the trail's veil
        readonly property real inkSquare: 0.9              // tiles: the ink square before each cell
        // paper filter (research R7): colors pulled toward the paper, a softer vignette on top.
        // MultiEffect's colorization multiplies the picture's luminance by this color, so it is
        // the paper's hue at full brightness (the paper #C9C5AB over its red channel): the light
        // of the picture stays, as with the mockup's "color" blend.
        readonly property color filterTint: "#FFFAD9"
        readonly property real filterAmount: 0.85
        readonly property real filterVignetteStart: 0.5
        readonly property real filterVignetteEdge: 0.26
        readonly property real filterVignetteCorner: 0.35
        // transitions (research R4), in ms
        readonly property int reveal: 1200                 // camouflage: the wave crosses the screen
        readonly property int lead: 200                    // camouflage: refraction ahead of the front
        readonly property int settle: 450                  // camouflage: after the trail, until the end
        readonly property int duration: 900                // wipe, tiles and crossfade (ease in-out)
    }
    // --- end spec 004 ----------------------------------------------------------------------------

    // --- spec 008 ---------------------------------------------------------------------------------
    // The band (transmissions, the critical band, the OSD): translucent ink with a halftone of dark
    // dots, light text, like the game's tutorial band (design-system §6, §10). Sizes in game px from
    // the approved mockup of the transmissions (spec 008); times in ms. Estimates, calibrated in the
    // VM.
    readonly property Notifies notify: Notifies {}
    component Notifies: QtObject {
        readonly property color band: Qt.rgba(0x1E / 255, 0x1D / 255, 0x19 / 255, 0.84)
        readonly property color bandDot: Qt.rgba(0, 0, 0, 0.32)
        readonly property real dotStep: 5                  // the halftone's pitch
        readonly property real dotRadius: 0.9
        readonly property color bandText: "#E6E1C8"
        readonly property color bandText2: Qt.rgba(0xE6 / 255, 0xE1 / 255, 0xC8 / 255, 0.62)
        readonly property color bandBody: Qt.rgba(0xE6 / 255, 0xE1 / 255, 0xC8 / 255, 0.9)
        readonly property color bandLine: Qt.rgba(0xE6 / 255, 0xE1 / 255, 0xC8 / 255, 0.14)
        readonly property color bandEdge: Qt.rgba(0xE6 / 255, 0xE1 / 255, 0xC8 / 255, 0.10)
        readonly property color bandShadow: Qt.rgba(0, 0, 0, 0.22)
        readonly property color bandTrack: Qt.rgba(0xD7 / 255, 0xD1 / 255, 0xB3 / 255, 0.22)
        readonly property color replyField: Qt.rgba(0, 0, 0, 0.25)
        readonly property real shadow: 3
        readonly property real line: 2                     // arcs, the action button's outline
        readonly property real block: 14                   // the urgency block on the left
        // corner (the default position)
        readonly property real stackW: 540
        readonly property real stackGap: 12
        readonly property real stackRight: 16
        readonly property real stackTop: 12                // below the bar
        // a transmission's padding: top, right, bottom, left (after the block)
        readonly property real padTop: 14
        readonly property real padRight: 22
        readonly property real padBottom: 18
        readonly property real padLeft: 36
        readonly property real who: 12                     // the speaker's square
        readonly property real titleGap: 11
        readonly property real bodyGap: 6
        readonly property real closeSize: 26
        // top band: the text in a centered column, the bands 2 px apart
        readonly property real topPad: 360
        readonly property real topGap: 2
        // subtitle: centered at the bottom, above the OSD's area
        readonly property real subtitleW: 1100
        readonly property real subtitleBottom: 210
        readonly property real subtitlePadLeft: 52
        // the critical band
        readonly property real critMinH: 230
        readonly property real critCol: 1080
        readonly property real critSide: 62
        readonly property real critPadTop: 40
        readonly property real critPadBottom: 38
        readonly property real critWhoSq: 14
        readonly property real critClose: 30
        readonly property real imageSize: 72
        readonly property real imageFrame: 2
        readonly property real actionH: 32
        readonly property real actionPad: 14
        readonly property real actionGap: 10
        readonly property int maxActions: 3
        readonly property int lines: 4
        readonly property int critLines: 3
        readonly property int previewLines: 9
        // The log's Options: one value column (game px between ◂ ▸) for its toggle and its choice, so
        // OFF and All sit on the same center (T057); "Do not disturb" stays whole, "Critical" fits.
        readonly property real logValueW: 92
        readonly property real lifeH: 3                    // the time line at the bottom
        readonly property real progressGap: 12
        readonly property real progressNumW: 54
        readonly property real replyH: 36
        // the OSD
        // 600 in spec 008; U13 (audit D-06, spec 010 item E): the number gets its own column after the
        // 300 meter (osdNumGap, then osdNumW, then the right margin), so the band grows to fit it:
        // 38 + 14 + 18 + 168 + 18 + 300 + 16 + 70 + 30 = 672.
        readonly property real osdW: 672
        readonly property real osdH: 72
        readonly property real osdBottom: 110
        readonly property real osdTop: 12                  // below the bar (or the critical band)
        readonly property real osdLabelW: 168
        readonly property real osdMeterW: 300
        readonly property real osdNumW: 70                 // the number's column: fits "100" and "MUTE"
        readonly property real osdNumGap: 16               // between the meter's end and that column
        readonly property real osdRight: 30                // the column's right edge to the band's
        // the top bar's counter (LOG 3 / DND 3)
        readonly property real counterSquare: 9
        // the typing and the times (FR-006, FR-007, FR-029)
        readonly property real cps: 90
        readonly property int typeMaxMs: 700
        readonly property int lowMs: 4000
        readonly property int normalMs: 6000
        readonly property int perCharsMs: 1000             // per perChars characters beyond freeChars
        readonly property int perChars: 80
        readonly property int freeChars: 120
        readonly property int maxMs: 12000
        readonly property int osdHold: 1200
        readonly property int sweep: 150                   // = motion.highlight
        readonly property int fade: 150
        readonly property int batchMs: 16                  // a flood is applied once per frame
        readonly property int saveMs: 500                  // the saved log's writes, together
    }
    // --- end spec 008 -----------------------------------------------------------------------------

    // --- spec 004 US6: the bar over the wallpaper (tone) -------------------------------------------
    // The top bar has no background of its own, so its colors follow the wallpaper under it: the
    // paper tone (today's tokens) over paper, the light tone over the dark scene and dark pictures
    // (spec 004 FR-028, the approved mockup). Components of the bar take `tone` (0 paper → 1 light)
    // and paint each role with hudColor(role, tone).
    //   ink: main text, time, a normal tab's ink, readings' labels · ink2: title, date, values, a
    //   dimmed tab's ink · rest: tab plate, vertical strips · sel / selInk: the selected (and
    //   hovered) tab's plate and ink · track / fill: meter · rule: the dotted rule · alert: critical
    //   barTrack: the bar's meter track, translucent ink, so it stays darker than any paper under it
    //   (an opaque lightGray track vanished over the vignette at the bar's right end)
    component HudTone: QtObject {
        property color ink
        property color ink2
        property color rest
        property color sel
        property color selInk
        property color track
        property color barTrack
        property color fill
        property color rule
        property color alert
    }
    readonly property HudTone hudPaper: HudTone {
        ink: root.color.darkGray
        ink2: root.color.mediumGray
        rest: root.color.lightGray
        sel: root.color.darkGray
        selInk: root.color.lightYellow
        track: root.color.lightGray
        barTrack: Qt.rgba(78 / 255, 75 / 255, 66 / 255, 0.19)    // darkGray over paper ≈ lightGray
        fill: root.color.darkGray
        rule: root.color.darkGray
        alert: root.color.alert
    }
    readonly property HudTone hudLight: HudTone {
        ink: Qt.rgba(215 / 255, 209 / 255, 179 / 255, 1)
        // 175,172,161 (was 150,148,140): a dimmed tab keeps 4.5:1 on its plate (004 acabamento)
        ink2: Qt.rgba(175 / 255, 172 / 255, 161 / 255, 1)
        rest: Qt.rgba(215 / 255, 209 / 255, 179 / 255, 0.16)
        sel: Qt.rgba(215 / 255, 209 / 255, 179 / 255, 1)
        selInk: Qt.rgba(78 / 255, 75 / 255, 66 / 255, 1)
        track: Qt.rgba(215 / 255, 209 / 255, 179 / 255, 0.22)
        barTrack: Qt.rgba(215 / 255, 209 / 255, 179 / 255, 0.22)
        fill: Qt.rgba(215 / 255, 209 / 255, 179 / 255, 1)
        rule: Qt.rgba(150 / 255, 148 / 255, 140 / 255, 0.75)
        alert: "#C0574A"
    }
    // "Bar contrast: High" (System Settings › Appearance; the owner's P2, 2026-10-27): over paper,
    // every text of the bar (secondary ones too) and the selected tab's plate in a darker ink, and a
    // paper plate (hudHighPlate) behind the texts that have no tab plate. The light tone is the same.
    readonly property color hudHighInk: "#2E2C27"
    readonly property color hudHighPlate: Qt.rgba(0xC9 / 255, 0xC5 / 255, 0xAB / 255, 0.55)
    readonly property HudTone hudPaperHigh: HudTone {
        ink: root.hudHighInk
        ink2: root.hudHighInk
        rest: root.color.lightGray
        sel: root.hudHighInk
        selInk: root.color.lightYellow
        track: root.color.lightGray
        barTrack: Qt.rgba(78 / 255, 75 / 255, 66 / 255, 0.19)
        fill: root.color.darkGray
        rule: root.color.darkGray
        alert: root.color.alert
    }
    // Below this mean luma (0–1) of a picture's top band, the bar takes the light tone.
    readonly property real hudLightBelow: 0.45

    // a → b by t (0–1), channel by channel, alpha included (as the mockup's rgba mix). At the ends
    // it returns a or b untouched, so tone 0 paints exactly today's colors.
    function toneMix(a: color, b: color, t: real): color {
        if (!(t > 0))
            return a;
        if (t >= 1)
            return b;
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }
    // The bar's color for one role (a HudTone property name) at tone t.
    function hudColor(role: string, t: real): color {
        return toneMix(hudPaper[role], hudLight[role], t);
    }
    // The same with the bar's contrast: `high` takes the paper end from hudPaperHigh.
    function hudColorAt(role: string, t: real, high: bool): color {
        return toneMix((high ? hudPaperHigh : hudPaper)[role], hudLight[role], t);
    }
    // --- end spec 004 US6 --------------------------------------------------------------------------
}
