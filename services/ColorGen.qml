pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

// Regenerates the palette whenever the wallpaper changes (and once at start,
// which also re-applies kitty + Hyprland border colours after a login).
Singleton {
    id: root
    readonly property string script: decodeURIComponent(
        Qt.resolvedUrl("../scripts/theme.py").toString().replace(/^file:\/\//, ""))
    property bool queued: false

    function init() {}
    // Settings → Theme & colours → App colours
    function appGroups() {
        return [Config.o.appGtk ? "gtk" : "", Config.o.appQt ? "qt" : "", Config.o.appFirefox ? "firefox" : "", Config.o.appBrowser ? "browser" : "", Config.o.appExtra ? "extra" : ""].filter(g => g)
    }
    readonly property string appsScript: decodeURIComponent(Qt.resolvedUrl("../scripts/apps_theme.py").toString().replace(/^file:\/\//, ""))
    function setApps(group, on) { Quickshell.execDetached(["python3", "-I", appsScript, on ? "apply" : "off", group]) }   // referenced from shell.qml so the singleton is created
    function generate() {
        if (proc.running) { queued = true; return }
        proc.command = ["python3", "-I", script, Palettes.source || Themes.source(), Quickshell.statePath("colors.json"),
                        Config.o.darkMode ? "dark" : "light", Config.o.scheme]
        proc.environment = { NR_APPS: appGroups().join(",") }
        proc.running = true
    }

    Connections {
        target: Wallpapers
        function onCurrentChanged() { if (!Wallpapers.live) root.generate() }    // videos: once their frame is made
        function onFramesTickChanged() { if (Wallpapers.live) root.generate() }
    }
    // Settings → Theme & colours: light/dark and colour style
    Connections {
        target: Config.o
        function onDarkModeChanged() { root.generate() }
        function onSchemeChanged() { root.generate() }
        function onThemeChanged() { root.generate() }
        function onPaletteChanged() { root.generate() }
        function onPaletteAccentChanged() { root.generate() }
    }
    // `hyprctl reload` resets borders to the config's colours: re-apply ours.
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "configreloaded") root.generate() }
    }
    Component.onCompleted: generate()

    Process {
        id: proc
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.warn("theme.py:", text.trim().split("\n").pop())
        }
        onExited: code => {
            if (code === 0) Theme.reloadColors()
            if (root.queued) { root.queued = false; root.generate() }
        }
    }
}
