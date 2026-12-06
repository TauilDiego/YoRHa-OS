pragma Singleton

import QtQuick
import Quickshell
import "../services"

// Every fixed UI text, in English like the game (FR-018). Kept in one place for future i18n.
Singleton {
    readonly property string cpu: "CPU"
    readonly property string mem: "RAM"
    readonly property string vol: "VOL"
    readonly property string bat: "BAT"
    readonly property string system: "SYSTEM"
    readonly property string charging: "+"         // after the battery percent while charging
    readonly property string muted: "MUTE"         // in place of the volume percent

    readonly property GalleryStrings gallery: GalleryStrings {}
    component GalleryStrings: QtObject {
        readonly property string title: "SYSTEM"
        readonly property string subtitle: "-Design System"
        readonly property string primitives: "Primitives"
        readonly property string square: "Square"
        readonly property string rules: "Rules"
        readonly property string rulePlain: "plain"
        readonly property string ruleDotted: "dotted"
        readonly property string ruleVertical: "vertical"
        readonly property string paper: "Paper"
        readonly property string headerButton: "Header button"
        readonly property string listItem: "List item"
        readonly property string selector: "Selector"
        readonly property string selectorDark: "dark"
        readonly property string selectorLight: "light"
        readonly property string meter: "Meter"
        readonly property string meterNormal: "normal"
        readonly property string meterCritical: "critical"
        readonly property string pageHeader: "Page header"
        readonly property string card: "Card"
        readonly property string cardTitle: "Status"
        readonly property string cardBody: "No error."
        readonly property string tabBar: "Tab bar"
        readonly property string cursorList: "Cursor list"
        readonly property string stateNormal: "normal"
        readonly property string stateHovered: "hovered"
        readonly property string stateSelected: "selected"
        readonly property string stateDimmed: "dimmed"
        readonly property var sampleList: ["Recovery", "Enhancements", "Support", "Materials", "Key Items"]
        readonly property var sampleTabs: ["MAP", "QUESTS", "ITEMS", "SYSTEM"]
        // Added by the gallery (T033).
        readonly property string squareInk: "ink"
        readonly property string squareLight: "light"
        readonly property string variantOpaque: "opaque"
        readonly property string variantPlain: "plain"
        readonly property string samplePageTitle: "Items"
        readonly property string samplePageSubtitle: "All Items"
        // spec 003: the settings pieces, on the gallery's second page (Tab)
        readonly property string page2Subtitle: "-Design System 2/7"
        readonly property string valueStepper: "Value stepper"
        readonly property string stepperMiddle: "middle"
        readonly property string stepperStart: "start"
        readonly property string stepperEnd: "end"
        readonly property string meterEditable: "editable"
        readonly property string meterInverted: "inverted"
        readonly property string keyHints: "Key hints"
        readonly property string optionRow: "Option row"
        readonly property string stateFocused: "focused"
        readonly property string descriptionCard: "Description card"
        readonly property string cardWithNote: "with note"
        readonly property string cursorListUnfocused: "Cursor list, unfocused"
        readonly property string popupFrame: "Pop-up frame"
        // spec 004: the wallpaper pieces, on the gallery's third page (Tab)
        readonly property string page3Subtitle: "-Design System 3/7"
        // spec 008: transmissions, the OSD and the text log (pages 5 and 6)
        readonly property string page5Subtitle: "-Design System 5/7"
        readonly property string page6Subtitle: "-Design System 6/7"
        readonly property string band: "Band"
        readonly property string overPaper: "over paper"
        readonly property string overDark: "over the dark scene"
        readonly property string transmission: "Transmission"
        readonly property string typingHalf: "typing (still at 50%)"
        readonly property string withActions: "with actions"
        readonly property string withReply: "with image, reply open"
        readonly property string withProgress: "with progress, low"
        readonly property string grouped: "grouped ×5"
        readonly property string criticalBand: "Critical band"
        readonly property string osd: "OSD"
        readonly property string positions: "Positions"
        readonly property string counter: "Bar counter"
        readonly property string logPopup: "Text log · pop-up body"
        readonly property string logPause: "Text log · pause-menu body"
        readonly property string actionButton: "Action button"
        readonly property string tags: "Tags"
        readonly property string scenes: "Scenes"
        readonly property string paperFilter: "Paper filter"
        readonly property string filterOn: "on"
        readonly property string filterOff: "off"
        readonly property string transitions: "Transitions"
        readonly property string groupedList: "Grouped list"
        readonly property string groupedListUnfocused: "unfocused"
        readonly property string pickerLayout: "List + preview + options"
        readonly property string frameAt: "%1 · %2"           // a transition's still frame: kind · when
        readonly property string camouflageAt: "700 ms"
        readonly property string halfway: "50%"
        // spec 007: the pause menu's pieces, on the gallery's fourth page (Tab)
        readonly property string page4Subtitle: "-Design System 4/7"
        readonly property string tabbedFrame: "Pop-up frame with tabs"
        readonly property string tabHovered: "%1 hovered"
        readonly property string searchHeader: "Search header"
        readonly property string confirmDialog: "Confirm dialog"
        readonly property string kiteOn: "kite on %1"
        readonly property string appIcon: "App icon"
        readonly property string genericIcon: "no icon"
        readonly property string workspaceMap: "Workspace map"
        readonly property string mapEmpty: "empty"
        readonly property string mapWindows: "windows"
        readonly property string mapChosen: "chosen"
        readonly property string statusCard: "Status card"
        readonly property string statusNote: "Battery not found."
        // spec 013: the game's motion, on the gallery's seventh page (Tab)
        readonly property string page7Subtitle: "-Design System 7/7"
        readonly property string scrollingLabel: "Scrolling label"
        readonly property string fits: "fits: still"
        readonly property string scrolls: "too long: holds, scrolls, holds, back"
        readonly property string synced: "two copies, one follows the other"
        readonly property string cut: "Reduce motion: cut"
        readonly property string shortText: "Wi-Fi"
        readonly property string longText: "Notifications from an application with a very long name"
        readonly property string typedTip: "Typed text, tip letter"
        readonly property string typedSample: "SETTINGS"
        // spec 013, front C: the choice pop-up
        readonly property string choicePopup: "Choice pop-up"
        readonly property string choiceSingle: "one value"
        readonly property string choiceMulti: "several, one marked at least"
        readonly property var choiceSample: ["home-5G", "home-2G", "office", "guest", "A network with a very long name"]
        // spec 013, front A: the list and the title, moving on their own
        readonly property string motionList: "Selection, pulse, cascade"
        readonly property string motionListNote: "the cursor moves every 1.6 s; the list comes in again every 8 s"
        readonly property string motionTitle: "Title"
        readonly property var motionItems: ["Display", "Sound", "Notifications", "Network", "Appearance"]
        readonly property var motionTitles: [["SYSTEM", "-Settings"], ["WINDOWS", "-Open Windows"], ["POWER", "-Session"]]
    }

    // --- spec 003: settings pop-up ---------------------------------------------------------
    readonly property SettingsStrings settings: SettingsStrings {}
    component SettingsStrings: QtObject {
        readonly property string title: "SYSTEM"
        readonly property string subtitle: "-Settings"
        readonly property string categories: "CATEGORIES"
        readonly property string count: "SETTINGS"        // "5 SETTINGS" and the card's SETTINGS row
        readonly property string defaultLabel: "DEFAULT"
        readonly property string nowLabel: "NOW"
        readonly property string on: "ON"
        readonly property string off: "OFF"
        readonly property string version: Product.pretty + " %1 · Hyprland"    // %1 = Updater.versionLabel (spec 014)
        readonly property string error: "Settings data unavailable."
        // key hints: the key, then what it does
        readonly property string keyUpDown: "↑↓"
        readonly property string keyRight: "→"
        readonly property string keyLeftRight: "←→"
        readonly property string keyEnter: "Enter"
        readonly property string keyEsc: "Esc"
        readonly property string select: "Select"
        readonly property string open: "Open"
        readonly property string close: "Close"
        readonly property string change: "Change"
        readonly property string back: "Back"
        // spec 013, front C: the choice pop-up's hints
        readonly property string choose: "Choose"
        readonly property string mark: "Mark"
        readonly property string cancel: "Cancel"
        readonly property string done: "Done"
        // spec 019: the texts of the SYSTEM rows the system answers (Sys* providers, FileWins)
        readonly property SysStrings sys: SysStrings {}
        // spec 021 (contracts/catalogo.md): SYSTEM › Top bar's texts that are not in the catalog JSON
        readonly property var topbar: ({
            trayApps: "%1 apps", trayAppsNone: "No apps yet", cityNone: "Not set", cityHint: "Type a city, then Enter.",
            locationFound: "%1", locationAuto: "Finds your city from your IP, sent to a location service."
        })
        // spec 017: SYSTEM › Power's rows of the lock screen, idle time and the lid
        readonly property PowerStrings power: PowerStrings {}
    }
    // spec 017 (FR-030, FR-046 to FR-049, FR-054, FR-064). The rows' texts by their setting (the
    // catalog repeats them only as a fallback, like the notifications'); values in the order of the
    // Settings key's ids. Battery and Profile keep the 019's texts.
    component PowerStrings: QtObject {
        readonly property var labels: ({
            "power.screenOff": "Screen off after",
            "power.lockAfter": "Lock after",
            "power.suspendAfter": "Suspend after",
            "power.lockBeforeSuspend": "Lock before suspend",
            "power.neverSleep": "Never sleep",
            "sys.power.lid": "Lid closed",
            "lock.clock": "Lock clock",
            "lock.info": "Lock information"
        })
        readonly property var descs: ({
            "power.screenOff": "Idle time before the screen turns off. Any key or mouse motion turns it back on.",
            "power.lockAfter": "Idle time before the session locks. The screen dims 10 seconds before, and moving the mouse or pressing a key stays.",
            "power.suspendAfter": "Idle time before the computer suspends. Programs that ask the system to stay awake still hold it.",
            "power.lockBeforeSuspend": "Locks the session before the computer sleeps, so it wakes up locked.",
            "power.neverSleep": "The computer never sleeps on its own: idle time only locks and turns the screen off. On a laptop, closing the lid locks and turns the built-in screen off. Only on AC power: on battery, closing the lid still suspends. Plugged in it stays awake with the lid closed, so don't bag it like this. POWER › Suspend still puts it to sleep, and so does the system's critical battery action, where UPower has one. With the lid closed and no other screen, overheating does too.",
            "sys.power.lid": "What closing the laptop lid does now. It follows the system's rule, and YoRHa-Shell turns off the built-in screen when another screen is on. With Never sleep on and the power plugged in, closing it only locks and turns the built-in screen off.",
            "lock.clock": "The clock in the middle of the lock screen.",
            "lock.info": "What the lock screen shows beside the password. Recommended: the battery, unread transmissions, when it locked and, with more than one layout, the keyboard. Minimum: only the battery."
        })
        readonly property var values: ({
            "power.screenOff": ["1 min", "2 min", "5 min", "10 min", "15 min", "30 min", "Never"],
            "power.lockAfter": ["1 min", "2 min", "5 min", "10 min", "15 min", "30 min", "Never"],
            "power.suspendAfter": ["5 min", "10 min", "15 min", "30 min", "60 min", "Never"],
            "lock.clock": ["Big", "Small", "None"],
            "lock.info": ["Recommended", "Minimum", "None"]
        })
        // Lid closed's value: what closing the lid does now (Lid.action ids)
        readonly property var lidActions: ({
            turnOff: "Turn off this screen",
            suspend: "Suspend",
            hibernate: "Hibernate",
            lockOnly: "Lock only",
            nothing: "Nothing",
            personConfig: "Your config handles the lid."
        })
        // with Never sleep on, where the power comes from (FR-090)
        readonly property string lockOnlyOnAC: "Lock only (on AC)"
        readonly property string onBattery: "%1 (on battery)"     // %1 = what the system's rule does (lidActions)
        readonly property string noLid: "No lid on this machine."
        // Lid closed's card (FR-046, FR-047, FR-049)
        readonly property string withScreen: "WITH ANOTHER SCREEN"
        readonly property string withoutScreen: "WITHOUT"
        readonly property string sleepMode: "SLEEP MODE"
        readonly property string lastSleep: "LAST SLEEP"
        readonly property var sleepModeNames: ({ s2idle: "s2idle (light)", deep: "deep", shallow: "shallow" })
        readonly property string staysAwake: "With the lid closed and no other screen, this machine stays awake."
        readonly property string deepOffer: "This machine can sleep deeper (deep) but uses s2idle. Enter copies the command that changes it; test it on this machine first, because some machines don't wake well from deep sleep."
        // Never sleep (amendment of 12.11, FR-080, FR-081, FR-084)
        readonly property string neverSleepOn: "Never sleep is on."
        readonly property string neverSleepNote: "Never sleep is on: on AC power, with the lid closed and no other screen, this machine locks and stays awake. On battery it follows the system's rule."
        readonly property string neverSleepBattery: "Never sleep is on, but this machine is on battery: closing the lid follows the system's rule. On AC power it locks and stays awake."
        readonly property string lidHoldRefused: "The system didn't let YoRHa-Shell hold the lid: closing it still follows the system's rule."
        readonly property string deepCopied: "Command copied. Run it in a terminal, then close the lid to test."
        // why the three idle rows are dimmed while another tool counts idle time (FR-054; 019 FR-004 amended)
        readonly property var toolHandles: ({
            hypridle: "hypridle is handling idle time.",
            swayidle: "swayidle is handling idle time."
        })
    }
    // --- spec 017: the lock screen (FR-008 to FR-017, FR-033, FR-052) --------------------------------
    readonly property LockStrings lock: LockStrings {}
    component LockStrings: QtObject {
        readonly property string title: "LOCKED"
        readonly property string subtitle: "-Session"
        readonly property string brand: Product.pretty                  // "YoRHa-Shell", under the clock
        readonly property string locked: "SESSION LOCKED"
        readonly property string lockedAt: "Locked at %1"               // %1 = the time it locked
        readonly property string unread: "%1 unread"                    // %1 = unread transmissions
        readonly property string failed: "Authentication failed."
        readonly property string lockedOut: "Too many failed attempts. Try again in %1."     // %1 = m:ss
        readonly property string capsLock: "Caps Lock is on."
        readonly property string lockingIn: "Locking in %1 s."          // the idle warning
        readonly property string stay: "Move the mouse or press a key to stay."
        readonly property string didNotSleep: "The computer didn't sleep: %1 held it."     // %1 = who
        readonly property string tooHot: "The computer got too hot with the lid closed (%1 °C) and went to sleep."     // %1 = °C (FR-090)
        readonly property string keyEnter: "Enter"
        readonly property string unlock: "Unlock"
        readonly property string keyEsc: "Esc"
        readonly property string clear: "Clear"
        // the key bar's phrase, left (the approved prototype, D3): what the person can do now
        readonly property string hint: "Enter your password to unlock."
        readonly property string hintChecking: "Checking your password…"
        readonly property string hintLockedOut: "Attempts are locked for now."
        // no key reached the lock screen for 60 s after a wake (FR-077); %1 = the command
        readonly property string noKeys: "No keyboard input? Ctrl+Alt+F3 → %1 shell restart"
        readonly property string checking: "Checking…"                  // beside the ring while PAM checks
        // the cards' titles
        readonly property string status: "Status"
        readonly property string authentication: "Authentication"
        // front A (T017): the Status rows' labels and the Authentication card's, as in the prototype
        readonly property string battery: "Battery"
        readonly property string transmissions: "Transmissions"
        readonly property string keyboard: "Keyboard"
        readonly property string user: "USER"
        readonly property string password: "Password"
    }
    component SysStrings: QtObject {
        // why a row is dimmed (FR-004): what this machine lacks
        readonly property string noOutput: "No sound output found."
        readonly property string noMic: "No microphone found."
        readonly property string noBacklight: "No backlight on this screen."
        readonly property string noBrightnessctl: "brightnessctl is not installed, so this can't change here."
        readonly property string noBattery: "No battery on this machine."
        readonly property string noUpower: "UPower is not installed."
        readonly property string noPowerProfiles: "power-profiles-daemon is not installed."
        // a write the system refused: the row goes back to the real value and the card says so (FR-002)
        readonly property string writeFailed: "That didn't work. This is the value in use."
        readonly property string soundWriteFailed: "The sound system didn't accept that. This is the value in use."
        readonly property string brightnessWriteFailed: "brightnessctl couldn't change the backlight. This is the value in use."
        readonly property string compositorWriteFailed: "The compositor didn't accept that. This is the value in use."
        readonly property string profileWriteFailed: "power-profiles-daemon didn't accept that. This is the profile in use."
        // state notes
        readonly property string micMuted: "The microphone is muted."
        readonly property string custom: "Custom"                      // a Caps Lock rule of the person's
        readonly property string charging: "charging"                  // "87% · charging"
        // Power › Profile: why performance is held back now (power-profiles-daemon's degradation reason)
        readonly property string profileLap: "Performance is limited while the laptop is on a lap."
        readonly property string profileHot: "Performance is limited while the machine is too hot."
        readonly property string scaleUnit: "%1%"                      // Interface scale: "110%"
        readonly property string pxUnit: "%1 px"                       // Top bar height: "68 px"
        readonly property string msUnit: "%1 ms"                       // Repeat delay: "300 ms"
        readonly property string empty: "—"                            // a list with nothing in it
        // Power › Profile's values, by power-profiles-daemon's id
        readonly property var profileNames: ({
            "power-saver": "Power saver",
            balanced: "Balanced",
            performance: "Performance"
        })
        // Caps Lock's values
        readonly property string capsLock: "Caps Lock"
        readonly property string capsEscape: "Escape"
        readonly property string capsControl: "Control"
        // Keyboard › Shortcuts (FR-030): what each key of yorha-shell.lua does, by the backend's id
        readonly property string modifierUnknown: "The compositor didn't say which key is the modifier, so this list shows SUPER."
        readonly property var shortcutNames: ({
            pause: "Pause menu",
            settings: "System settings",
            wallpaper: "Wallpaper picker",
            log: "Text log",
            dnd: "Do not disturb",
            volumeUp: "Volume up",
            volumeDown: "Volume down",
            mute: "Mute",
            micMute: "Microphone mute",
            brightnessUp: "Brightness up",
            brightnessDown: "Brightness down"
        })
        // the catalog of proof (shell/fixtures/settings-proof.json)
        readonly property string proofWriteFailed: "The proof provider refused that write."
        // Display › Night light (spec 019, luz-noturna; SysNight): the values, why the rows are dimmed
        // (FR-060, FR-061), the card's notes (Edge Cases, FR-064) and its rows before NOW
        readonly property var nightModes: ["Off", "On", "Scheduled", "Sunset to sunrise"]
        readonly property var nightWarmths: ["Low", "Medium", "High", "Max"]
        readonly property string nightNoTool: "hyprsunset is not installed."
        readonly property string nightForeign: "%1 is running and sets the screen colors. Night light here stays off while it runs."
        readonly property string nightSame: "Starts and ends at the same time."
        readonly property string nightNoPlace: "No place for this time zone. Using %1 to %2."
        readonly property string nightPolarDay: "The sun doesn't set today. Night light stays off."
        readonly property string nightPolarNight: "The sun doesn't rise today. Night light stays on."
        readonly property string nightFailed: "Night light could not start: %1."
        readonly property string nightWarmUntil: "Warm until %1"
        readonly property string nightNeutralUntil: "Neutral until %1"
        readonly property string nightWarm: "Warm"
        readonly property string nightNeutral: "Neutral"
        readonly property string nightOff: "Off"
        readonly property string nightPlaceFrom: "%1, from the time zone"
        readonly property string nightKelvin: "%1 K"
        readonly property string nightStateLabel: "STATE"
        readonly property string nightSunsetLabel: "SUNSET"
        readonly property string nightSunriseLabel: "SUNRISE"
        readonly property string nightPlaceLabel: "PLACE"
        readonly property string nightKelvinLabel: "KELVIN"
    }

    // --- spec 004: wallpaper (picker, catalog, transitions) --------------------------------------
    // spec 014: newer versions (services/Updater.qml, SYSTEM › Updates).
    readonly property UpdateStrings updates: UpdateStrings {}
    component UpdateStrings: QtObject {
        readonly property string noticeTitle: "Update available"
        readonly property string noticeBody: "Version %1 is ready. Open SYSTEM › Updates to install it."
        readonly property string notInstalled: "Not installed with yorha"
        readonly property string upToDate: "Up to date"
        readonly property string checking: "Checking…"
        readonly property string couldNotCheck: "Could not check"
        readonly property string noNewer: "No newer version."
        readonly property string enterCloses: "Enter closes this window."
        readonly property string noTerminalTitle: "No terminal to update in"
        readonly property string noTerminalBody: "Run in a terminal: %1 update"
        // spec 015 (FR-024): the installed boot and login themes are not the version in use's
        readonly property string bootLoginTitle: "Boot and login themes"
        readonly property string bootLoginBody: "The ones installed in the system are not this version's. To refresh them, run in a terminal: %1 boot-login install"
        // spec 015 (contracts/sinal.md): the sign of a newer version
        readonly property string barTag: "UPDATE"             // the top bar's ■ UPDATE <version>
        readonly property var signLabels: ["Bar", "Menu", "Bar and menu", "Each login", "Off"]   // Settings "updates.sign", in order
    }
    readonly property WallpaperStrings wallpaper: WallpaperStrings {}
    component WallpaperStrings: QtObject {
        readonly property string title: "WALLPAPER"
        readonly property string subtitle: "-Select"
        // list groups
        readonly property string scenes: "SCENES"
        readonly property string images: "IMAGES"
        readonly property string video: "VIDEO"
        // options card
        readonly property string options: "Options"
        readonly property string monitor: "Monitor"
        readonly property string allMonitors: "All monitors"
        readonly property string transition: "Transition"
        readonly property var transitionLabels: ({ camouflage: "Camouflage", wipe: "Wipe", tiles: "Tiles", crossfade: "Crossfade" })
        readonly property string paperFilter: "Paper filter"
        readonly property string on: "On"
        readonly property string off: "Off"
        // information
        readonly property string type: "Type"
        readonly property string layers: "Layers"
        readonly property string motion: "Motion"
        readonly property string nowOn: "Now on"
        readonly property string all: "ALL"
        readonly property string none: "—"
        readonly property var typeLabels: ({ scene: "Scene", image: "Image", video: "Video" })
        readonly property string layerPaper: "Paper · Vignette"
        readonly property string layerDark: "Dark paper"
        readonly property string layerPicture: "Picture · Paper filter"
        readonly property string layerPictureRaw: "Picture"
        readonly property string layerArcs: "Arcs"
        readonly property string layerBeams: "Beams"
        readonly property string layerRules: "Rules"
        readonly property string motionSlow: "Slow"
        readonly property string motionNone: "None"
        // key hints
        readonly property string keySelect: "Select"
        readonly property string keyApply: "Apply"
        readonly property string keyOptions: "Options"
        readonly property string keyChange: "Change"
        readonly property string keyBack: "Back"
        readonly property string keyClose: "Close"
        // catalog entries without a JSON of their own
        readonly property string videoName: "Videos"
        readonly property string videoText: "Video wallpapers come later, once the optimization phase (U6) measures what they cost."
        readonly property string notYet: "NOT YET"
        readonly property string imageText: "A picture from your wallpaper folder. The paper filter pulls its colors toward the paper and adds the vignette; turn it off to see the picture as it is."
        // %1 = the folder
        readonly property string emptyFolder: "Put pictures in %1"
        // the picker (US2): the applied mark in the list, joins, the footer
        readonly property string mark: "●"
        readonly property string separator: " · "
        readonly property string listSeparator: ", "
        readonly property string footer: Product.pretty + " %1 · %2"         // %1 = the version, %2 = how many monitors
        readonly property string oneMonitor: "1 monitor"
        readonly property string manyMonitors: "%1 monitors"
    }
    // --- end spec 004 ----------------------------------------------------------------------------

    // --- spec 007: pause menu ---------------------------------------------------------------------
    readonly property PauseStrings pause: PauseStrings {}
    component PauseStrings: QtObject {
        // tabs: label, title and subtitle (the title row under the tab bar)
        readonly property var tabs: ({
            apps: { label: "APPS", title: "APPS", subtitle: "-Launcher" },
            windows: { label: "WINDOWS", title: "WINDOWS", subtitle: "-Open Windows" },
            displays: { label: "DISPLAYS", title: "DISPLAYS", subtitle: "-Arrangement" },   // spec 018
            system: { label: "SYSTEM", title: "SYSTEM", subtitle: "-Settings" },
            power: { label: "POWER", title: "POWER", subtitle: "-Session" },
            log: { label: "LOG", title: "LOG", subtitle: "-Text Log" }          // spec 013 (US8)
        })
        // the footer's left text
        readonly property string appsFooter: "%1 apps · type to search"        // %1 = how many
        readonly property string windowsFooter: "%1 windows · %2 workspaces"
        readonly property string powerFooter: "Up %1"                          // %1 = uptime
        // key hints (the keys themselves are Strings.settings.key*)
        readonly property string keyTab: "Tab"
        readonly property string nextTab: "Next tab"
        readonly property string open: "Open"
        readonly property string options: "Options"
        readonly property string clear: "Clear"
        readonly property string focus: "Focus"
        readonly property string actions: "Actions"
        readonly property string confirm: "Confirm"
        readonly property string cancel: "Cancel"
        // APPS: groups, search, preview, options, info
        readonly property string pinned: "PINNED"
        readonly property string allApps: "ALL APPS"
        readonly property string search: "SEARCH"
        readonly property string results: "%1 RESULTS"
        readonly property string oneResult: "1 RESULT"
        readonly property string noMatch: "No apps match."
        readonly property string noMatchTitle: "No match"
        readonly property string noMatchText: "Check the spelling, or search by what the app does."
        readonly property string opened: "Opened: %1 times"
        readonly property string openedOnce: "Opened: once"
        readonly property string neverOpened: "Not opened yet"
        readonly property string runningWindow: "Running: 1 window"
        readonly property string runningWindows: "Running: %1 windows"
        readonly property string appOptions: "Options"
        readonly property string workspace: "Workspace"
        readonly property string current: "Current"
        readonly property string pinnedOption: "Pinned"
        readonly property string category: "Category"
        readonly property string command: "Command"
        readonly property string windows: "Windows"
        readonly property string inTerminal: "%1 · in a terminal"
        readonly property string none: "—"
        readonly property var categories: ({
            System: "System", Network: "Network", Media: "Media", Office: "Office",
            Development: "Development", Graphics: "Graphics", Game: "Game", Other: "Other"
        })
        // WINDOWS
        readonly property string workspaceN: "WORKSPACE %1"
        readonly property string special: "SPECIAL"
        readonly property string focusedMark: "●"
        readonly property string noWindows: "No open windows."
        readonly property string noWindowsText: "No open windows. Open an app in APPS."
        readonly property string windowActions: "Actions"
        readonly property string floating: "Floating"
        readonly property string close: "Close"
        readonly property string go: "Go"
        readonly property string app: "App"
        readonly property string monitor: "Monitor"
        readonly property string size: "Size"
        readonly property string sizeValue: "%1 × %2"
        readonly property string tiled: "Tiled"
        readonly property string floatingState: "Floating"
        readonly property string windowFoot: "%1 · %2"                         // Tiled · 1280 × 720
        readonly property string mapEmpty: "Empty"
        // POWER: the actions, what they do, what happens now, why one is off, the dialog
        readonly property var powerLabels: ({
            lock: "Lock", logout: "Log out", suspend: "Suspend",
            hibernate: "Hibernate", reboot: "Reboot", poweroff: "Shut down"
        })
        readonly property var powerTexts: ({
            lock: "Locks the screen. Your apps keep running, and your password unlocks it.",
            logout: "Ends the session and goes back to the login screen.",
            suspend: "Keeps the session in memory and sleeps. A key or opening the lid wakes it.",
            hibernate: "Saves the session to disk and turns the computer off.",
            reboot: "Closes every app and starts the computer again.",
            poweroff: "Closes every app and turns the computer off."
        })
        readonly property string windowsWillClose: "%1 open windows will close."
        readonly property string oneWindowWillClose: "1 open window will close."
        readonly property string noWindowWillClose: "No open window will close."
        readonly property string sessionStays: "The session stays as it is."
        readonly property string unsavedMayAsk: "Apps with unsaved work may ask first."
        readonly property string notSupported: "Not supported on this machine."
        readonly property string notAllowed: "Not allowed."
        readonly property string holding: "%1: %2"                             // who: why
        readonly property string dialogTitle: "%1?"                            // Shut down?
        readonly property string confirmation: "Confirmation"
        readonly property string asked: "Asked"
        readonly property string noneAsked: "None"
        readonly property string now: "Now"
        readonly property string available: "Available"
        readonly property string unavailable: "Unavailable"
        readonly property string refused: "The system refused: %1"
        readonly property string lastRefused: "Last time, the system refused %1: %2"
        readonly property string running: "Asking the system…"
        // the status card
        readonly property string status: "Status"
        readonly property string user: "USER"
        readonly property string host: "HOST"
        readonly property string uptime: "UPTIME"
        readonly property string battery: "BATTERY"
        readonly property string windowsCount: "WINDOWS"
        readonly property string noError: "NO ERROR"
        readonly property string noBattery: "—"
        readonly property string uptimeHM: "%1h %2m"
        readonly property string uptimeM: "%1m"
        readonly property string uptimeD: "%1d %2h"
        readonly property string charging: "%1% +"
        readonly property string percent: "%1%"
        // short errors when a tab's test data is missing or broken (the card says it; the log says why)
        readonly property string appsError: "App data unavailable."
        readonly property string windowsError: "Window data unavailable."
        readonly property string sessionError: "Session data unavailable."
    }
    // --- end spec 007 -----------------------------------------------------------------------------
    // --- spec 008: transmissions, the text log, the OSD, the Notifications options ---------------
    readonly property NotifyStrings notify: NotifyStrings {}
    component NotifyStrings: QtObject {
        // the text log
        readonly property string title: "LOG"
        readonly property string subtitle: "-Transmissions"
        readonly property string footer: Product.pretty + " %1 · notification server"   // %1 = the version
        readonly property string now: "NOW"
        readonly property string earlier: "EARLIER"
        readonly property string newTag: "NEW"
        readonly property string critical: "CRITICAL"
        readonly property string transmission: "Transmission"
        readonly property string options: "Options"
        readonly property string overflow: "+%1 in log"          // %1 = unread ones that left early
        readonly property string moreInLog: "More in log"
        readonly property string reply: "Reply"
        readonly property string send: "Enter Send"
        readonly property string cancel: "Esc Cancel"
        readonly property string unknown: "Unknown"
        readonly property string count: "×%1"                    // a grouped transmission
        readonly property string page: "%1/%2"                   // the critical band's pages
        readonly property string close: "×"
        // the preview's notes
        readonly property string closedNote: "The app closed this notification."
        readonly property string earlierNote: "From an earlier session."
        readonly property string answeredNote: "Answered: %1"
        readonly property string emptyTitle: "No transmissions."
        readonly property string emptyText: "Nothing here yet. New transmissions land here."
        // the log's options and information
        readonly property string dnd: "Do not disturb"
        readonly property string show: "Show"
        readonly property string showAll: "All"
        readonly property string showUnread: "Unread"
        readonly property string showCritical: "Critical"
        readonly property string clearAll: "Clear all"
        readonly property string clear: "Clear"
        readonly property string on: "On"
        readonly property string off: "Off"
        readonly property string unread: "Unread"
        readonly property string kept: "Kept"
        readonly property string keptOf: "%1 / %2"
        readonly property string server: "Server"
        readonly property string serverOn: "Running"
        readonly property string serverOff: "Unavailable"
        readonly property string app: "App"
        readonly property string received: "Received"
        readonly property string urgency: "Urgency"
        readonly property string status: "Status"
        readonly property var urgencyLabels: ({ low: "Low", normal: "Normal", critical: "Critical" })
        readonly property string statusWaiting: "Waiting"
        readonly property string statusAnswered: "Answered"
        readonly property string statusClosed: "Closed"
        readonly property string statusEarlier: "Earlier session"
        readonly property string dateFormat: "yyyy.MM.dd HH:mm"
        readonly property string timeFormat: "HH:mm"
        // key hints
        readonly property string keyDelete: "Del"
        readonly property string keyAction: "Action"
        readonly property string keyDismiss: "Dismiss"
        readonly property string keyOptions: "Options"
        readonly property string keySelect: "Select"
        readonly property string keyChange: "Change"
        readonly property string keyBack: "Back"
        readonly property string keyClose: "Close"
        // the OSD
        readonly property string volume: "VOLUME"
        readonly property string mute: "MUTE"
        readonly property string micOn: "MIC ON"
        readonly property string micOff: "MIC OFF"
        readonly property string brightness: "BRIGHTNESS"
        // the top bar's counter
        readonly property string counterLog: "LOG"
        readonly property string counterDnd: "DND"
        // the system's voice (FR-003)
        readonly property var voices: ({ relay: "Relay 01", yorhaos: Product.pretty, system: "System" })
        readonly property string serverMissing: "Notification server unavailable"
        readonly property string serverMissingText: "Another program owns the notification name (%1). Transmissions stay off until it quits."
        // the Notifications category of the settings (FR-039, FR-042)
        readonly property string category: "Notifications"
        readonly property var prefLabels: ({
            dnd: "Do not disturb", position: "Position", osdPosition: "OSD position", voice: "System voice",
            log: "Text log", logSize: "Log size", monitor: "Monitor", onScreen: "On screen",
            duration: "Duration", typing: "Typing", fullscreen: "In fullscreen"
        })
        readonly property var prefValues: ({
            position: ["Corner", "Top band", "Subtitle"],
            osdPosition: ["Bottom", "Top"],
            voice: ["Relay 01", Product.pretty, "System"],
            log: ["Session only", "Saved"],
            logSize: ["100", "50", "200"],
            monitor: ["Focused"],
            onScreen: ["3", "1", "5"],
            duration: ["Normal", "Short", "Long"],
            fullscreen: ["Hold", "Show"]
        })
        readonly property var prefDescs: ({
            dnd: "Keeps transmissions off the screen. Critical ones still show, and everything waits in the text log. The top bar shows DND and the unread count. Default: Off.",
            position: "Where transmissions appear. Corner: under the top bar, on the right. Top band: full-width bands under the bar. Subtitle: centered at the bottom, like the Pod's lines. Default: Corner.",
            osdPosition: "Where the volume, microphone and brightness display appears: centered at the bottom, or under the top bar. Default: Bottom.",
            voice: "The name " + Product.pretty + " speaks with in its own messages. Apps keep their own names. Default: Relay 01.",
            log: "Session only keeps the text log in memory until you log out. Saved also writes the last messages to disk, readable only by you; going back to Session only deletes that file. Default: Session only.",
            logSize: "How many transmissions the text log keeps. The oldest go first. Default: 100.",
            monitor: "Where transmissions appear: the focused monitor when they arrive, or always the same one. Default: Focused.",
            onScreen: "How many transmissions show at once, at most. When one more arrives, or the stack no longer fits the screen, the oldest moves to the text log. Default: 3.",
            duration: "How long transmissions stay on screen, unless the app asks for a time. Short is two thirds; Long is half again. Default: Normal.",
            typing: "Types the text in, as the Pod speaks. Off shows it whole at once. Default: On.",
            fullscreen: "With a full-screen window in focus, Hold keeps transmissions in the text log, as do not disturb does; Show lets them through. Default: Hold."
        })
        // the samples the injector sends through the real path (FR-032, mockup)
        readonly property var samples: ({
            normal: { app: "Firefox", title: "Download finished", body: "archlinux-2026.10.01-x86_64.iso is in Downloads." },
            actions: { app: "Calendar", title: "Stand-up in 10 minutes", body: "Daily sync · Room 2 and online.", actions: [["open", "Open"], ["later", "Snooze"]] },
            reply: { app: "Chat", title: "Mika", body: "Are you still coming tonight? I saved you a seat by the window." },
            critical: { app: "Battery", title: "Battery at 5%", body: "Plug in the charger. The system suspends at 3%." },
            flood: { app: "Mail", title: "New message", body: "Message %1 of 5." },
            long: { app: "Build", title: "The nightly build finished with warnings in three packages and one test that took longer than usual", body: "Packages: quickshell, hyprland, yorha-shell. The slow test was settings/persist, at 4.2 s against 1.1 s yesterday. Nothing failed, but the warnings repeat the same deprecation notice about the old layer-shell namespace, which the next release removes. The full log is in ~/builds/nightly.log, and a summary was mailed to you. Run yorha build --verbose to see every step again." },
            progress: { app: "Downloads", title: "archlinux.iso", body: "Downloading…", value: 40 },
            low: { app: "Updates", title: "3 updates available", body: "They install the next time you restart." },
            script: { app: "script.sh", title: "Step %1 of 100", body: "Job %1 finished." },
            system: { title: "Welcome back", body: "Transmissions are on. The text log keeps what you missed." }
        })
    }
    // --- end spec 008 ----------------------------------------------------------------------------

    // --- spec 018: the DISPLAYS tab (copy from the approved prototype, 1794017700-da09) -----------------
    // Every text of the tab, its dialogs and SYSTEM › Display's shortcut lives here (FR-069). %1… are
    // filled with .arg(). Front 0 froze the list; a new text goes through whoever coordinates.
    readonly property DisplaysStrings displays: DisplaysStrings {}
    component DisplaysStrings: QtObject {
        // the page
        readonly property string profile: "PROFILE"                      // the header, before the set
        readonly property string builtIn: "Built-in"                     // the card's model, embedded screen
        readonly property string builtInScreen: "Built-in screen"        // the footer's description
        readonly property string offArea: "OFF"                          // the area of the screens that are off
        readonly property string allScreens: "ALL SCREENS"
        readonly property string optionsTitle: "%1  %2"                  // number, port
        readonly property string listItem: "%1  %2"
        // the footer's left text
        readonly property string footerOn: "%1 · %2 · %3 × %4 logical px"    // port, description, lw, lh
        readonly property string footerMirror: "%1 · %2 · same as %3"
        readonly property string footerOff: "%1 · off"
        readonly property string footerMoving: "Arrows jump to the next place where the screen fits, edge to edge."
        readonly property string applying: "Applying…"
        readonly property string applyingArrangement: "Applying the arrangement…"
        // the rows of a screen (FR-005)
        readonly property var rows: ({
            screen: { label: "Screen", desc: "Off takes the screen out of the arrangement; its windows move to the others." },
            resolution: { label: "Resolution", desc: "From the screen's own list of modes. %1 × %2 is its native one, the sharpest." },
            refresh: { label: "Refresh rate", desc: "Only the rates this screen offers at this resolution." },
            scale: { label: "Scale", desc: "Only scales that give whole pixels: %1 × %2 at %3 is %4 × %5." },
            orientation: { label: "Orientation", desc: "Turn it when the screen stands on its side. R and Shift+R on the map do the same." },
            mirror: { label: "Mirror", desc: "Shows another screen's picture, at that screen's resolution." },
            main: { label: "Main screen", desc: "Workspace 1 and the pointer start here. Saved for this set of screens." }
        })
        // the ALL SCREENS group
        readonly property var allRows: ({
            identify: { label: "Identify screens", desc: "A big number on each screen, the same as on the map." },
            apply: { label: "Apply", desc: "Applies now; you get %1 s to keep it, or it goes back." },
            undo: { label: "Undo changes", desc: "Back to what the screens show now." },
            forget: { label: "Forget this arrangement", desc: "Back to what your config says for these screens. You still get %1 s to keep it, or it goes back." }
        })
        // values
        readonly property string stateOn: "On"
        readonly property string stateOff: "Off"
        readonly property string yes: "Yes"
        readonly property string no: "No"
        readonly property string sizeValue: "%1 × %2"
        readonly property string hzValue: "%1 Hz"
        readonly property string scaleValue: "%1×"
        readonly property var orientations: ["Normal", "90°", "180°", "270°"]
        readonly property var rotations: ["", "90°", "180°", "270°"]          // the card's mark (none for Normal)
        readonly property string rotationMark: "↻ %1"
        readonly property string mirrorOff: "Off"
        readonly property string mirrorOf: "Same as %1"
        readonly property string cardMode: "%1×%2 · %3 Hz · %4×"
        readonly property string cardOff: "Off"
        readonly property string position: "%1,%2"
        // marks
        readonly property string markMain: "MAIN"
        readonly property string markConfig: "CONFIG"
        // why a row is dimmed (FR-006, FR-010, FR-013)
        readonly property string lastOn: "The last screen on can't be turned off."
        readonly property string noModes: "This screen gives no list of modes."
        readonly property string scaleNotOffered: " %1× isn't offered: %2 ÷ %1 isn't whole."
        readonly property string mirroredCantMirror: "Another screen mirrors this one, so it can't mirror in turn."
        readonly property string offOrMirroring: "Turn the screen on (and off mirroring) to change this."
        readonly property string configNote: "Your hyprland.lua also sets this screen. What you apply here stays until you edit that line; then your file stands."
        // the key plate under the map
        readonly property string keyMove: "M"
        readonly property string move: "Move"
        readonly property string keyRotate: "R"
        readonly property string rotate: "Rotate"
        readonly property string keySwap: "S"
        readonly property string swap: "Swap"
        readonly property string keyIdentify: "I"
        readonly property string identify: "Identify"
        readonly property string keyApply: "A"
        readonly property string apply: "Apply"
        readonly property string keyUndo: "Z"
        readonly property string undo: "Undo"
        readonly property string moving: "Moving %1"
        readonly property string keyArrows: "←↑→↓"
        readonly property string place: "Place"
        readonly property string drop: "Drop"
        readonly property string cancel: "Cancel"
        readonly property string options: "Options"
        readonly property string choose: "Choose"
        readonly property string change: "Change"
        readonly property string applied: "APPLIED"
        readonly property string oneNotApplied: "%1 CHANGE NOT APPLIED"
        readonly property string manyNotApplied: "%1 CHANGES NOT APPLIED"
        readonly property string overlapPlate: "OVERLAP"
        readonly property string notTouching: "%1 NOT TOUCHING"
        // messages (FR-014, FR-020, FR-026, FR-030, FR-040, FR-044, FR-048, FR-051)
        readonly property string nothingToApply: "Nothing to apply: the screens already show this."
        readonly property string nothingToUndo: "Nothing to undo."
        readonly property string undone: "Back to what the screens show now."
        readonly property string nothingSaved: "This menu has nothing saved for these screens."
        readonly property string overlap: "Two screens overlap. Hyprland refuses overlapping screens: move one so they only touch."
        readonly property string onlyOnHavePlace: "Only screens that are on, and not mirroring, have a place on the map."
        readonly property string oneScreenNoMove: "With one screen there's nowhere to move it."
        readonly property string noPlace: "No place for it that way."
        readonly property string rotateNeedsOn: "Turn the screen on (and off mirroring) to rotate it."
        readonly property string noSwap: "No screen touching this one to swap with."
        readonly property string swapped: "%1 and %2 swapped places. A applies."
        readonly property string placed: "%1 placed. A applies."
        readonly property string scaleMoved: "Scale moved to %1: %2 doesn't give whole pixels at %3 × %4."
        readonly property string refused: "%1 didn't take %2 × %3 @ %4 Hz. Put back how it was."
        readonly property string reverted: "Reverted: the screens are back to how they were."
        readonly property string timedOut: "No answer: the screens went back to how they were."
        readonly property string keepTooLate: "Too late: the screens had already gone back. Nothing was kept."
        readonly property string kept: "Kept and saved for %1. Applied at every login and whenever these screens connect."
        readonly property string keptConfig: "Kept and saved for %1. Your hyprland.lua also sets %2: this stays until you edit that line. Then your file stands."
        readonly property string notSaved: "Kept for this session, but not saved: %1"
        readonly property string checking: "Saved. Checking the screens…"
        readonly property string drift: "%1 changed after Apply: %2 is %3, not %4. This menu didn't do it and won't fight it. What you kept stays saved."
        readonly property var driftFields: ({ position: "position", mode: "mode", scale: "scale", transform: "orientation" })
        readonly property string fileWon: "You edited the line for %1 in your hyprland.lua: your file stands, and this menu forgot what it had saved for that screen."
        readonly property string twins: "%1 and %2 look the same, so they're told apart by the port: swapping their cables swaps their arrangements. Identify shows which is which."
        readonly property string substitute: "%1 no longer offers %2: it uses %3 until that mode is back. The saved one stays."
        readonly property string connected: "Screen connected. Using the arrangement saved for %1."
        readonly property string connectedNew: "Screen connected. These screens have nothing saved yet: the new one went to the right."
        readonly property string disconnected: "%1 disconnected. Using the arrangement saved for %2."
        // a screen left, and the screens that stay have nothing saved (front B, for front C's service)
        readonly property string disconnectedNew: "%1 disconnected. These screens have nothing saved yet."
        readonly property string trialEnded: " Nothing was kept from the arrangement you were trying."
        readonly property string draftDropped: " Your changes weren't applied."
        readonly property string unreadableState: "The saved arrangements couldn't be read, so your config's rules hold. The file is set aside as displays.lua.bak."
        readonly property string newerState: "The saved arrangements were written by a newer YoRHa-Shell; they are left as they are."
        // why Apply is off (FR-027); keys are Compositor.displays.reason
        readonly property var reasons: ({
            none: "This compositor can't arrange screens.",
            missing: "Apply is off: Hyprland hasn't loaded YoRHa-Shell's display side. Check the include line at the top of hyprland.lua, then reload Hyprland.",
            version: "Apply is off: Hyprland still runs another version of YoRHa-Shell's display side. Reload Hyprland to load this one.",
            unreadable: "Apply is off: Hyprland's display side gave an answer this shell can't read."
        })
        // the trial's dialog (FR-020)
        readonly property string keepTitle: "Keep this arrangement?"
        readonly property string keepBody: "The screens go back to how they were in %1 s."
        readonly property string keepMini: "Keep? %1 s"
        readonly property string keep: "Keep"
        readonly property string revert: "Revert"
        // Esc with changes (FR-017)
        readonly property string leaveTitle: "Leave without applying?"
        readonly property string leaveOne: "%1 change is not applied yet."
        readonly property string leaveMany: "%1 changes are not applied yet."
        readonly property string discard: "Discard"
        readonly property string stay: "Stay"
        // SYSTEM › Display (FR-058)
        readonly property string arrange: "Arrange displays…"
        readonly property string displayAbout: "Brightness and night light. Arranging your displays has its own tab."
    }
    // --- end spec 018 ----------------------------------------------------------------------------

    // --- spec 020: SYSTEM › Network (front A owns NetworkStrings) and SYSTEM › Bluetooth (front B owns
    // BluetoothStrings); the shared words of the live list and its dialogs are in LiveStrings (front 0).
    readonly property LiveStrings live: LiveStrings {}
    component LiveStrings: QtObject {
        readonly property string actions: "Actions"
        readonly property string type: "Type"
        readonly property string show: "Show"
        readonly property string hide: "Hide"
        readonly property string submit: "Submit"
        readonly property string confirm: "Confirm"
        readonly property string cancel: "Cancel"
        readonly property string keyType: "Type"
        readonly property string erase: "Erase"
        readonly property string empty: "Nothing here yet."
    }
    readonly property NetworkStrings network: NetworkStrings {}
    component NetworkStrings: QtObject {
        readonly property string about: "Wi-Fi and cable. Pick a network to connect; the password is asked here."
        readonly property string listCaption: "Networks"
        readonly property string scanning: "Searching for networks…"
        readonly property string noNetworks: "No network in range."
        readonly property string wifiOffList: "Wi-Fi is off. Turn it on to see the networks around."
        readonly property string noService: "NetworkManager is not running, so the network can't be read here."
        readonly property string noWifi: "No Wi-Fi adapter on this machine."
        readonly property string wifiFailed: "Wi-Fi adapter found, but its driver didn't start. Power the computer off completely, then on again."
        readonly property string wifiBlocked: "Wi-Fi is blocked by a switch or key on the machine."
        readonly property string noCable: "No network cable on this machine."
        readonly property string cableOut: "Cable unplugged"
        readonly property string cableIn: "Connected"
        readonly property string cableNoIp: "Cable in, no address yet"
        readonly property string connected: "Connected"
        readonly property string connecting: "Connecting…"
        readonly property string saved: "Saved"
        readonly property string secured: "Secured"
        readonly property string open: "Open"
        readonly property string failed: "Failed"
        readonly property string connect: "Connect"
        readonly property string disconnect: "Disconnect"
        readonly property string forget: "Forget"
        readonly property string signal: "Signal"
        readonly property string security: "Security"
        readonly property string address: "IP address"
        readonly property string speed: "Speed"
        readonly property string passwordTitle: "Password"
        readonly property string passwordText: "Enter the password of %1."
        readonly property string wrongPassword: "Wrong password. Try again."
        readonly property string tooShort: "A Wi-Fi password has at least 8 characters."
        readonly property string networkDesc: "A wireless network in range. Enter connects; a saved one connects on its own."
        readonly property var bars: ["None", "Weak", "Fair", "Good", "Excellent"]
        readonly property string device: "Device"
        readonly property string airplaneList: "Airplane mode is on. Turn it off to see the networks around."
        readonly property string airplaneNote: "Wi-Fi and Bluetooth are off. Turning this off gives back what was on."
        readonly property string enterprise: "This network needs a company sign-in, set up outside the shell."
        readonly property string failedNote: "Couldn't connect. Enter tries again."
        readonly property string noServiceList: "NetworkManager is not running, so the networks can't be listed."
    }
    readonly property BluetoothStrings bluetooth: BluetoothStrings {}
    component BluetoothStrings: QtObject {
        readonly property string about: "Paired devices, and pairing new ones."
        readonly property string listCaption: "Devices"
        readonly property string searching: "Searching for devices…"
        readonly property string noDevices: "No paired device. Turn on Pair a device to look for one."
        readonly property string offList: "Bluetooth is off. Turn it on to use your devices."
        readonly property string noService: "The Bluetooth service (bluez) is not running."
        readonly property string noAdapter: "No Bluetooth adapter on this machine."
        readonly property string blocked: "Bluetooth is blocked by a switch or key on the machine."
        readonly property string connected: "Connected"
        readonly property string connecting: "Connecting…"
        readonly property string pairing: "Pairing…"
        readonly property string paired: "Paired"
        readonly property string nearby: "Nearby"
        readonly property string pair: "Pair"
        readonly property string connect: "Connect"
        readonly property string disconnect: "Disconnect"
        readonly property string forget: "Forget"
        readonly property string battery: "Battery"
        readonly property string kind: "Type"
        readonly property string address: "Address"
        readonly property string pinTitle: "Pairing"
        readonly property string confirmText: "Does %1 show the code %2?"
        readonly property string pinText: "Type the PIN shown on %1, or 0000 if it has none."
        readonly property string deviceDesc: "A Bluetooth device. Enter shows what can be done with it."
        // front B
        readonly property string disconnecting: "Disconnecting…"
        readonly property string aDevice: "A device"
        readonly property string authorizeText: "Pair with %1?"
        readonly property string passkeyText: "Type the 6-digit code shown on %1."
        readonly property string displayText: "Type %2 on %1, then press its Enter key."
        readonly property string failPair: "Pairing did not finish. Put the device in pairing mode and try again."
        readonly property string failConnect: "Could not connect. Is the device on and in range?"
        readonly property string needsOn: "Turn Bluetooth on first."
        readonly property string noAgent: "Devices that show a code need bluetoothctl (bluez-utils) to pair."
        readonly property var kinds: ({ keyboard: "Keyboard", mouse: "Mouse", headset: "Headset", audio: "Speaker", phone: "Phone", gamepad: "Gamepad", other: "Device" })
    }
    // --- end spec 020 ----------------------------------------------------------------------------

    // --- spec 021 (front 0, contracts/): the new bar, the popup card, the tray, the weather --------
    // Final texts are reviewed at the junction; the fronts read these names.
    readonly property var bar: ({
        awake: "AWAKE",
        night: "NIGHT",
        charging: "+",
        tips: {
            wifi: "Wi-Fi · %1", wired: "Wired", noInternet: "No internet", wifiOff: "Wi-Fi is off", airplane: "Airplane mode",
            btOff: "Bluetooth is off", btOn: "Bluetooth is on", btConnected: "Bluetooth · %1",
            volume: "Volume %1%", muted: "Muted",
            battery: "Battery %1%", batteryTime: "Battery %1% · %2", charging: "Charging %1%", chargingTime: "Charging %1% · full in %2",
            layout: "Keyboard layout: %1"
        },
        hoursMinutes: "%1 h %2 min",
        minutes: "%1 min"
    })
    readonly property var popup: ({
        date: "DATE",
        update: "UPDATE",
        tray: "TRAY",
        footerKey: "SYSTEM › %1",
        setCity: "Set your city",
        byIp: "by IP",
        updated: "updated %1",
        feels: "Feels like %1",
        youHave: "You have %1.",
        updateNow: "Update now",
        notes: "Notes",
        weekdays: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    })
    readonly property var tray: ({
        places: { pinned: "Pinned", drawer: "Drawer", hidden: "Hidden" },
        noAnswer: "No answer from the app.",
        empty: "No app is in the tray.",
        notRunning: "not running"
    })
    readonly property var weather: ({
        conditions: {
            "clear-day": "Clear", "clear-night": "Clear", "few-clouds": "Partly cloudy", "cloudy": "Cloudy", "fog": "Fog",
            "rain": "Rain", "snow": "Snow", "storm": "Thunderstorm"
        },
        locationNotFound: "Location not found.",
        noData: "No weather data yet.",
        updatedAgo: "Updated %1 h ago",
        locating: "Finding your location…",
        searching: "Searching…",
        noResults: "No city found.",
        saveFailed: "Could not save the city.",
        credit: "Weather data by Open-Meteo.com (CC BY 4.0)."
    })
    // --- end spec 021 ------------------------------------------------------------------------------
}
