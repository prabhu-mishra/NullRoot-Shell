pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../config"

// Three ways to run the desktop. Normal: everything on. Developer: the things
// that keep the GPU and CPU busy for looks alone are turned down, so the IDE,
// emulator and browser get the machine and the laptop stays cooler. Lite: the
// same, for older and low-memory computers; it turns itself on once, the first
// time NullRoot starts on a computer with less than 4.5 GB of memory.
// Going back to Normal puts every setting back the way you had it.
Singleton {
    id: root
    readonly property bool dev: Config.o.mode === "developer"
    readonly property bool lite: Config.o.mode === "lite"
    readonly property bool light: dev || lite      // anything turned down
    readonly property string name: lite ? "Lite" : dev ? "Developer" : "Normal"

    // shell settings Developer mode changes, and the value it uses
    readonly property var lean: ({
        motion: 0,               // no shell animations
        borderStyle: "solid",    // the turning gradient border redraws every frame
        focusGlow: false,
        themeIntro: false
    })
    // what's turned down, for Settings and the control centre
    readonly property var summary: [
        { icon: "animation",       text: "Animations off, in the shell and in Hyprland" },
        { icon: "blur_off",        text: "No blur, shadows or dimming of windows" },
        { icon: "border_style",    text: "A plain window border instead of the moving one" },
        { icon: "widgets",         text: "Busy desktop widgets hidden (visualiser, lyrics, graphs); light ones like the clock and Screen time stay" },
        { icon: "wallpaper",       text: "A live wallpaper stops and shows a still picture" }
    ]

    function set(mode, why) {
        if (mode !== "developer" && mode !== "lite") mode = "normal"
        const was = Config.o.mode
        if (mode === was) return
        // leaving Developer or Lite: your own settings come back first
        if (was === "developer" || was === "lite") {
            const saved = Config.o.modeSaved ?? {}
            for (const k in lean) Config.set(k, saved[k] !== undefined ? saved[k] : Config.defaults[k])
            if (saved.widgetsEnabled !== undefined) Config.set("widgetsEnabled", saved.widgetsEnabled)
            Config.set("modeSaved", {})
        }
        if (mode !== "normal") {
            const saved = {}
            for (const k in lean) saved[k] = Config.o[k]
            Config.set("modeSaved", saved)
            for (const k in lean) Config.set(k, lean[k])
        }
        Config.set("mode", mode)
        if (mode !== "normal") applyHypr()
        else Quickshell.execDetached(["hyprctl", "reload"])     // hyprland.lua + your Settings overrides come back
        Quickshell.execDetached(["notify-send", "-a", "NullRoot",
            mode === "developer" ? "Developer mode" : mode === "lite" ? "Lite mode" : "Normal mode",
            mode === "developer" ? "Animations, blur and busy widgets are off. More power for your work."
            : mode === "lite" ? (why ?? "Animations, blur and busy widgets are off, so NullRoot runs smoothly on this computer.") + " Settings → System → Mode changes it."
            : "Everything is back the way you had it."])
    }
    function toggle() { set(light ? "normal" : "developer") }

    function applyHypr() {
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false }, dim_inactive = false } })"])
    }
    // after a login or a config reload, Hyprland starts from hyprland.lua again
    Timer { id: again; interval: 900; onTriggered: if (root.dev) root.applyHypr() }
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "configreloaded") again.restart() } }
    Component.onCompleted: { if (light) again.restart(); firstLook.running = true; widgetsBack.start() }
    // (1.29) the modes used to hide every widget; now they keep the light ones.
    // If a mode from before turned your widgets off, they come back, once.
    // (also when the config finishes loading after that, which turns light on)
    onLightChanged: if (light) widgetsBack.restart()
    Timer {
        id: widgetsBack
        interval: 2500
        onTriggered: {
            const saved = Config.o.modeSaved ?? {}
            if (!root.light || saved.widgetsEnabled === undefined) return
            const s = Object.assign({}, saved)
            Config.set("widgetsEnabled", s.widgetsEnabled)
            delete s.widgetsEnabled
            Config.set("modeSaved", s)
        }
    }

    // the first time NullRoot starts on this computer: little memory → Lite, once
    // (a flag file, not a setting, so a config reload can never ask again)
    Process {
        id: firstLook
        command: ["sh", "-c", 'f="${XDG_STATE_HOME:-$HOME/.local/state}/nullroot/lite-checked"; [ -e "$f" ] && exit; mkdir -p "${f%/*}" && touch "$f"; awk \'/MemTotal/ { printf "%.1f", $2 / 1048576 }\' /proc/meminfo']
        stdout: StdioCollector {
            onStreamFinished: {
                const gb = parseFloat(text)
                if (gb > 0 && gb < 4.5 && Config.o.mode === "normal")
                    root.set("lite", "This computer has " + gb + " GB of memory, so NullRoot turned on Lite mode: animations, blur and busy widgets are off.")
            }
        }
    }
}
