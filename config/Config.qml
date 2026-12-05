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
        barNotifs: true, barPower: true,
        clock24h: true, clockSeconds: false, clockDate: true,
        // control centre
        ccMedia: true, ccGauges: true, ccNotifications: true,
        // widgets
        widgetsEnabled: true,
        // notifications
        popupTimeout: 6, popupPosition: "right",
        // display scale for every monitor; 0 = whatever hyprland.lua says
        displayScale: 0,
        // battery charge limit in %; 0 = leave it alone
        chargeLimit: 0,
        // terminal: prompt "pills" | "minimal" | "own", greeting, transient prompt
        termPrompt: "pills", termGreeting: true, termTransient: true,
        // windows / input (hyprland) overrides: { "general:gaps_in": 5, ... }
        hypr: ({})
    })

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
            property bool clock24h: true
            property bool clockSeconds: false
            property bool clockDate: true

            property bool ccMedia: true
            property bool ccGauges: true
            property bool ccNotifications: true

            property bool widgetsEnabled: true

            property int popupTimeout: 6
            property string popupPosition: "right"

            property real displayScale: 0
            property int chargeLimit: 0
            property string termPrompt: "pills"
            property bool termGreeting: true
            property bool termTransient: true
            property var hypr: ({})
        }
    }
}
