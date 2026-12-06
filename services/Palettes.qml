pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Ready-made colour themes (scripts/palettes.py): Nord, Gruvbox, Nightfox,
// Tokyo Night, Catppuccin, Dracula, Rosé Pine, Everforest, Kanagawa.
// Config.o.palette is "wallpaper" (colours from your wallpaper) or a theme
// id; Config.o.paletteAccent picks that theme's main colour ("" = its own).
Singleton {
    id: root
    property var list: []
    readonly property bool fromWallpaper: !Config.o.palette || Config.o.palette === "wallpaper"
    readonly property var current: list.find(p => p.id === Config.o.palette) ?? null
    // the variant you see: light only if the theme has one
    readonly property var shown: current ? (Config.o.darkMode || !current.hasLight ? current.dark : current.light) : null

    // what scripts/theme.py should start from, or "" for the wallpaper
    readonly property string source: fromWallpaper ? "" : "palette:" + Config.o.palette + (Config.o.paletteAccent ? ":" + Config.o.paletteAccent : "")

    function use(id) {
        if (id === Config.o.palette) return
        Config.set("paletteAccent", "")
        Config.set("palette", id)
    }
    function accent(name) { Config.set("paletteAccent", name === shown?.primary ? "" : name) }

    Process {
        running: true
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/palettes.py", "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.list = JSON.parse(text) } catch (e) {} } }
    }
}
