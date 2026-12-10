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
        // Developer ⇄ Lite: the same settings are turned down, so only the name changes
        if ((was === "developer" || was === "lite") && mode !== "normal") {
            Config.set("mode", mode)
            say(mode, why)
            return
        }
        // leaving Developer or Lite: your own settings come back first
        if (was === "developer" || was === "lite") {
            const saved = Config.o.modeSaved ?? {}
            for (const k in lean) Config.set(k, saved[k] !== undefined ? saved[k] : Config.defaults[k])
            if (saved.widgetsEnabled !== undefined) Config.set("widgetsEnabled", saved.widgetsEnabled)
            restoreHypr(saved.hypr)
            Config.set("modeSaved", {})
        }
        if (mode !== "normal") {
            const saved = {}
            for (const k in lean) saved[k] = Config.o[k]
            Config.set("modeSaved", saved)
            for (const k in lean) Config.set(k, lean[k])
        }
        Config.set("mode", mode)
        if (mode !== "normal") hyprRead.running = true     // remember Hyprland's own values, then turn them down
        say(mode, why)
    }
    function say(mode, why) {
        Quickshell.execDetached(["notify-send", "-a", "NullRoot",
            mode === "developer" ? "Developer mode" : mode === "lite" ? "Lite mode" : "Normal mode",
            mode === "developer" ? "Animations, blur and busy widgets are off. More power for your work."
            : mode === "lite" ? (why ?? "Animations, blur and busy widgets are off, so NullRoot runs smoothly on this computer.") + " Settings → System → Mode changes it."
            : "Everything is back the way you had it."])
    }
    function toggle() { set(light ? "normal" : "developer") }
    // the control centre tile: Normal → Developer → Lite → Normal
    function cycle() { set(lite ? "normal" : dev ? "lite" : "developer") }

    function applyHypr() {
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false }, dim_inactive = false } })"])
    }
    // Hyprland's own animation, blur, shadow and dim settings, read before a
    // mode turns them down and put back when it ends. (Not a config reload:
    // that also redoes the monitors, and with scale "auto" the screen and any
    // open panel jump to another size for a moment.)
    readonly property var hyprKeys: ["animations:enabled", "decoration:blur:enabled", "decoration:shadow:enabled", "decoration:dim_inactive"]
    Process {
        id: hyprRead
        command: ["sh", "-c", 'for o in "$@"; do hyprctl getoption "$o" -j | tr -d "\n"; echo; done', "sh"].concat(root.hyprKeys)
        stdout: StdioCollector {
            onStreamFinished: {
                const vals = {}
                for (const line of text.split("\n")) {
                    try { const o = JSON.parse(line); vals[o.option] = !!(o.bool ?? o.int) } catch (e) {}
                }
                if (!root.light) return                       // already back to Normal
                if (root.hyprKeys.every(k => vals[k] !== undefined))
                    Config.set("modeSaved", Object.assign({}, Config.o.modeSaved ?? {}, { hypr: vals }))
                root.applyHypr()
            }
        }
    }
    function restoreHypr(v) {
        if (!v || hyprKeys.some(k => v[k] === undefined)) {  // a mode from an older version: start from hyprland.lua
            Quickshell.execDetached(["hyprctl", "reload"])
            return
        }
        const b = k => v[k] ? "true" : "false"
        Quickshell.execDetached(["hyprctl", "eval",
            `hl.config({ animations = { enabled = ${b("animations:enabled")} }, decoration = { blur = { enabled = ${b("decoration:blur:enabled")} }, shadow = { enabled = ${b("decoration:shadow:enabled")} }, dim_inactive = ${b("decoration:dim_inactive")} } })`])
    }
    // after a login or a config reload, Hyprland starts from hyprland.lua again
    Timer { id: again; interval: 900; onTriggered: if (root.light) root.applyHypr() }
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
