pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every user preference, persisted to ~/.local/state/.../config.json.
// NullRoot Settings writes here; the rest of the shell binds to it, so a
// change shows up everywhere at once. Read:  Config.o.<name>
// Write: Config.set("<name>", value)   (saves to disk after a short pause)
Singleton {
    id: root

    readonly property alias o: opts

    function set(key, value) {
        if (opts[key] === undefined) { console.warn("Config: unknown key", key); return }
        opts[key] = value
        saveTimer.restart()
    }
    function reset(key) {
        if (defaults[key] === undefined) return
        set(key, defaults[key])
    }

    // Defaults, also used by reset(). Keep in step with the adapter below.
    readonly property var defaults: ({
        // appearance
        darkMode: true, scheme: "scheme-tonal-spot", fontFamily: "Roboto",
        rounding: 1.0, motion: 1.0, panelOpacity: 0.94,
        // bar
        barStyle: "islands", workspaceCount: 5,
        barStart: true, barMedia: true, barActiveWindow: true, barTray: true,
        barNotifs: true, barPower: true, barPhone: true,
        clock24h: true, clockSeconds: false, clockDate: true,
        // control centre
        ccMedia: true, ccGauges: true, ccNotifications: true,
        // sound
        volumeBoost: false,
        // widgets
        widgetsEnabled: true, modeWidgets: "light",
        // notifications
        popupTimeout: 6, popupPosition: "right",
        // display scale for every monitor; 0 = whatever hyprland.lua says
        displayScale: 0,
        // battery charge limit in %; 0 = leave it alone
        chargeLimit: 0,
        // terminal: prompt "pills" | "minimal" | "own", greeting, transient prompt
        termPrompt: "pills", termGreeting: true, termTransient: true,
        // focus border: "flow" | "comet" | "still" | "solid"; seconds per turn; glow around focused window
        borderStyle: "comet", borderSpeed: 6, focusGlow: true,
        // bar: which screen edge, and the animated border around its islands
        barPosition: "top", barBorder: true, barRadius: 16,
        // night light: manual on, colour temperature (K), schedule none | custom | sun
        nightLight: false, nightTemp: 4000, nightSchedule: "none", nightFrom: "21:00", nightTo: "07:00",
        // idle: minutes until lock / screen off / sleep (0 = never); stay awake while media plays
        welcomeDone: false, idleSaver: 3, idleLock: 5, idleScreenOff: 10, idleSuspend: 0, idleMedia: true,
        // weather + clock panel; place found by name, stored as coordinates
        weatherPlace: "", weatherLat: 0, weatherLon: 0, weatherUnit: "c",
        weatherAuto: true,
        // the Marketplace list; "" = NullRoot's own (github.com/prabhu-mishra/NullRoot-Marketplace)
        marketIndex: "",      // find the place from the internet address until one is picked by hand
        // updates badge, clipboard history, screen capture
        // picture-in-picture: follow | stay, small | medium | large, corner br | bl | tr | tl
        // control centre quick toggles, in order (null = the default set)
        ccToggles: null,
        // Momo, the companion: on, corner br|bl|tr|tl, size, sounds
        momoEnabled: true, momoCorner: "br", momoSize: 1.0, momoSounds: true, momoVolume: 0.45,
        // when Momo speaks up on her own
        momoRemind: true, momoBreaks: true, momoBreakMin: 90, momoBattery: true, momoHeat: true, momoUpdates: true, momoChatter: false, momoPhone: true,
        // nicknames for KDE Connect devices: { deviceId: "Xiaomi Pad 6" }
        phoneNames: ({}),
        // optional AI: off | openai (any OpenAI-compatible API) | anthropic; key kept in ~/.config/nullroot/momo-keys.json
        momoAi: "off", momoAiModel: "", momoAiBase: "",
        // dynamic island in the bar instead of the bottom OSD; richer lock screen
        dynIsland: true, chargePop: true, lockWidgetsOn: true, drivesLockOff: false,
        claudeNotifyDone: true, claudeNotifyAsk: true, claudeQuietFocused: true, claudeAskWait: 120,
        iconTheme: "", cursorTheme: "", cursorSize: 24,
        sddmBackground: "wallpaper", sddmBlur: 0.7, sddmDim: 0.35, sddmClock: "stacked", sddmSeconds: false, sddmGreeting: true, sddmPower: true,
        lockWidgets: [{ type: "calendar", style: "month", x: 0.12, y: 0.4, size: 1 }, { type: "progress", style: "rings", x: 0.12, y: 0.68, size: 1 },
                      { type: "weather", style: "hourly", x: 0.88, y: 0.4, size: 1 }, { type: "sun", style: "arc", x: 0.88, y: 0.68, size: 1 }], lockMedia: true, lockWeather: true, lockNotifs: true,
        // theme preset id ("" = colours from your wallpaper) and what it replaced
        theme: "", themeBackup: null,
        // other apps in the shell's colours (scripts/apps_theme.py)
        appGtk: true, appQt: true, appFirefox: true, appBrowser: true, appExtra: true,
        pipMode: "follow", pipSize: "small", pipCorner: "br",
        updatesCheck: true, clipHistory: true, clipMax: 200, recordAudio: false, captureDir: "",
        // windows / input (hyprland) overrides: { "general:gaps_in": 5, ... }
        // a layout per workspace: { "2": "tile" | "scroll" | "float" }
        wsLayouts: ({}),
        // titlebar over floating windows
        floatBar: true,
        // a short reveal when you pick a theme (modules/wallpaper/ThemeIntro.qml)
        themeIntro: true,
        mode: "normal", modeSaved: {},
        palette: "wallpaper", paletteAccent: "",
        wsPerMonitor: false,
        // Language & region
        dateOrder: "dmy", weekStart: 1,
        worldClocks: [],
        // touchpad gestures (services/Gestures.qml)
        gestures: true,
        // per screen: { "eDP-1": { mode, x, y, transform, mirror } }
        screens: ({}),
        hypr: ({})
    })

    // Your settings are read before anyone uses them. Without this they arrive a
    // moment later, and whatever a service applies as it starts (Hyprland options,
    // layouts, the mode) used the defaults, so it was lost after every login.
    Component.onCompleted: file.waitForJob()
    Timer { id: saveTimer; interval: 400; onTriggered: file.writeAdapter() }

    FileView {
        id: file
        path: Quickshell.statePath("config.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }

        adapter: JsonAdapter {
            id: opts
            property bool darkMode: true
            property string scheme: "scheme-tonal-spot"
            property string fontFamily: "Roboto"
            property real rounding: 1.0
            property real motion: 1.0
            property real panelOpacity: 0.94

            property string barStyle: "islands"
            property int workspaceCount: 5
            property bool barStart: true
            property bool barMedia: true
            property bool barActiveWindow: true
            property bool barTray: true
            property bool barNotifs: true
            property bool barPower: true
            property bool barPhone: true
            property bool momoPhone: true
            property var phoneNames: ({})
            property bool clock24h: true
            property bool clockSeconds: false
            property bool clockDate: true

            property bool ccMedia: true
            property bool ccGauges: true
            property bool ccNotifications: true
            property bool volumeBoost: false    // output volume up to 150%

            property bool widgetsEnabled: true
            property string modeWidgets: "light"   // Developer / Lite mode: light | none | all (services/Widgets.qml)

            property int popupTimeout: 6
            property string popupPosition: "right"

            property real displayScale: 0
            property int chargeLimit: 0
            property string termPrompt: "pills"
            property bool termGreeting: true
            property bool termTransient: true
            property string borderStyle: "comet"
            property real borderSpeed: 6
            property bool focusGlow: true
            property string barPosition: "top"
            property bool barBorder: true
            property real barRadius: 16          // island corner radius in px; 16 = full pill
            property bool nightLight: false
            property int nightTemp: 4000
            property string nightSchedule: "none"
            property string nightFrom: "21:00"
            property string nightTo: "07:00"
            property bool welcomeDone: false
            property int idleSaver: 3
            property int idleLock: 5
            property int idleScreenOff: 10
            property int idleSuspend: 0
            property bool idleMedia: true
            property string weatherPlace: ""
            property real weatherLat: 0
            property real weatherLon: 0
            property string weatherUnit: "c"
            property bool weatherAuto: true
            property string marketIndex: ""
            property bool updatesCheck: true
            property var ccToggles: null
            property bool momoEnabled: true
            property string momoCorner: "br"
            property real momoSize: 1.0
            property bool momoSounds: true
            property real momoVolume: 0.45
            property bool momoRemind: true
            property bool momoBreaks: true
            property int momoBreakMin: 90
            property bool momoBattery: true
            property bool momoHeat: true
            property bool momoUpdates: true
            property bool momoChatter: false
            property string momoAi: "off"
            property string momoAiModel: ""
            property string momoAiBase: ""
            property bool dynIsland: true
            property bool chargePop: true        // the island grows when the charger goes in or out
            property bool lockWidgetsOn: true
            property bool drivesLockOff: false
            // Claude Code hook (services/ClaudeWatch.qml)
            property bool claudeNotifyDone: true
            property bool claudeNotifyAsk: true
            property bool claudeQuietFocused: true
            property int claudeAskWait: 120         // seconds the notch waits for your answer before the terminal asks
            property string iconTheme: ""          // Settings → Icons & cursor (scripts/looks.py); "" = leave as it is
            property string cursorTheme: ""        // set again each time NullRoot starts
            property int cursorSize: 24
            // the SDDM login screen (Settings → Lock screen → Login screen)
            property string sddmBackground: "wallpaper"     // or a picture's path
            property real sddmBlur: 0.7
            property real sddmDim: 0.35
            property string sddmClock: "stacked"             // stacked | line
            property bool sddmSeconds: false
            property bool sddmGreeting: true
            property bool sddmPower: true     // Settings → Accounts: Google Drives off while locked
            // lock screen widgets: [{ type, style, x, y (middle, 0–1 of the screen), size }] (services/Widgets.qml lockKinds)
            property var lockWidgets: [{ type: "calendar", style: "month", x: 0.12, y: 0.4, size: 1 }, { type: "progress", style: "rings", x: 0.12, y: 0.68, size: 1 },
                                       { type: "weather", style: "hourly", x: 0.88, y: 0.4, size: 1 }, { type: "sun", style: "arc", x: 0.88, y: 0.68, size: 1 }]
            property bool lockMedia: true
            property bool lockWeather: true
            property bool lockNotifs: true
            property string theme: ""
            property var themeBackup: null
            property bool appGtk: true
            property bool appQt: true
            property bool appFirefox: true
            property bool appBrowser: true
            property bool appExtra: true
            property string pipMode: "follow"
            property string pipSize: "small"
            property string pipCorner: "br"
            property bool clipHistory: true
            property int clipMax: 200
            property bool recordAudio: false
            property string captureDir: ""
            property var wsLayouts: ({})
            property bool floatBar: true
            property bool themeIntro: true
            property string mode: "normal"      // normal | developer | lite (services/Modes.qml)
            property var modeSaved: ({})        // your settings from before Developer mode
            property string palette: "wallpaper"   // wallpaper | a ready-made theme (services/Palettes.qml)
            property string paletteAccent: ""      // that theme's main colour; "" = its own
            property bool wsPerMonitor: false
            property string dateOrder: "dmy"
            property int weekStart: 1
            property var worldClocks: []
            property bool gestures: true
            property var screens: ({})
            property var hypr: ({})
        }
    }
}
