pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../config"

// Two ways to run the desktop. Normal: everything on. Developer: the things
// that keep the GPU and CPU busy for looks alone are turned down, so the IDE,
// emulator and browser get the machine and the laptop stays cooler.
// Going back to Normal puts every setting back the way you had it.
Singleton {
    id: root
    readonly property bool dev: Config.o.mode === "developer"

    // shell settings Developer mode changes, and the value it uses
    readonly property var lean: ({
        motion: 0,               // no shell animations
        widgetsEnabled: false,   // desktop widgets and the polling behind them (cava, lyrics, graphs)
        borderStyle: "solid",    // the turning gradient border redraws every frame
        focusGlow: false,
        themeIntro: false
    })
    // what's turned down, for Settings and the control centre
    readonly property var summary: [
        { icon: "animation",       text: "Animations off, in the shell and in Hyprland" },
        { icon: "blur_off",        text: "No blur, shadows or dimming of windows" },
        { icon: "border_style",    text: "A plain window border instead of the moving one" },
        { icon: "widgets",         text: "Desktop widgets hidden, so nothing polls in the background" },
        { icon: "wallpaper",       text: "A live wallpaper stops and shows a still picture" }
    ]

    function set(mode) {
        if (mode !== "developer") mode = "normal"
        if (mode === Config.o.mode) return
        if (mode === "developer") {
            const saved = {}
            for (const k in lean) saved[k] = Config.o[k]
            Config.set("modeSaved", saved)
            for (const k in lean) Config.set(k, lean[k])
        } else {
            const saved = Config.o.modeSaved ?? {}
            for (const k in lean) Config.set(k, saved[k] !== undefined ? saved[k] : Config.defaults[k])
            Config.set("modeSaved", {})
        }
        Config.set("mode", mode)
        if (mode === "developer") applyHypr()
        else Quickshell.execDetached(["hyprctl", "reload"])     // hyprland.lua + your Settings overrides come back
        Quickshell.execDetached(["notify-send", "-a", "NullRoot", "-i", mode === "developer" ? "utilities-terminal" : "preferences-desktop",
            mode === "developer" ? "Developer mode" : "Normal mode",
            mode === "developer" ? "Animations, blur and widgets are off. More power for your work." : "Everything is back the way you had it."])
    }
    function toggle() { set(dev ? "normal" : "developer") }

    function applyHypr() {
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false }, dim_inactive = false } })"])
    }
    // after a login or a config reload, Hyprland starts from hyprland.lua again
    Timer { id: again; interval: 900; onTriggered: if (root.dev) root.applyHypr() }
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "configreloaded") again.restart() } }
    Component.onCompleted: if (dev) again.restart()
}
