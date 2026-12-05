pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

// Live Hyprland options for Settings → Windows / Input.
// Changes go through `hyprctl eval` (no config file is edited). The values you
// changed are kept in Config.o.hypr and applied again at start and after every
// `hyprctl reload`, so they behave like part of your config.
Singleton {
    id: root

    // name -> { type: "int"|"float"|"bool"|"str", min, max }
    readonly property var options: ({
        "general:gaps_in":               { type: "int",   min: 0, max: 30 },
        "general:gaps_out":              { type: "int",   min: 0, max: 60 },
        "general:border_size":           { type: "int",   min: 0, max: 8 },
        "general:layout":                { type: "str" },
        "general:resize_on_border":      { type: "bool" },
        "decoration:rounding":           { type: "int",   min: 0, max: 30 },
        "decoration:active_opacity":     { type: "float", min: 0.5, max: 1 },
        "decoration:inactive_opacity":   { type: "float", min: 0.5, max: 1 },
        "decoration:dim_inactive":       { type: "bool" },
        "decoration:blur:enabled":       { type: "bool" },
        "decoration:blur:size":          { type: "int",   min: 1, max: 20 },
        "decoration:blur:passes":        { type: "int",   min: 1, max: 6 },
        "decoration:shadow:enabled":     { type: "bool" },
        "decoration:shadow:range":       { type: "int",   min: 0, max: 40 },
        "animations:enabled":            { type: "bool" },
        "input:kb_layout":               { type: "str" },
        "input:kb_options":              { type: "str" },
        "input:follow_mouse":            { type: "int",   min: 0, max: 3 },
        "input:sensitivity":             { type: "float", min: -1, max: 1 },
        "input:touchpad:natural_scroll": { type: "bool" },
        "input:touchpad:tap_to_click":   { type: "bool" },
        "input:touchpad:disable_while_typing": { type: "bool" },
        "misc:disable_hyprland_logo":    { type: "bool" }
    })

    // Live values read back from Hyprland (name -> value)
    property var values: ({})
    readonly property var overrides: Config.o.hypr ?? {}

    function value(name, fallback) {
        return values[name] !== undefined ? values[name] : fallback
    }
    function isOverridden(name) { return overrides[name] !== undefined }

    function set(name, v) {
        const o = Object.assign({}, overrides)
        o[name] = v
        Config.set("hypr", o)
        const nv = Object.assign({}, values); nv[name] = v; values = nv
        apply(name, v)
    }
    // Forget our overrides and go back to what hyprland.lua says.
    function resetAll() {
        Config.set("hypr", {})
        Quickshell.execDetached(["hyprctl", "reload"])
        reloadTimer.restart()
    }

    function luaValue(name, v) {
        const t = options[name]?.type
        if (t === "str") return JSON.stringify(String(v))
        if (t === "bool") return v ? "true" : "false"
        if (t === "int") return String(Math.round(v))
        return String(Math.round(v * 1000) / 1000)
    }
    // "decoration:blur:size", 3  ->  hl.config({ decoration = { blur = { size = 3 } } })
    function lua(name, v) {
        const parts = name.split(":")
        let body = `["${parts[parts.length - 1]}"] = ${luaValue(name, v)}`
        for (let i = parts.length - 2; i >= 0; i--) body = `${parts[i]} = { ${body} }`
        return `hl.config({ ${body} })`
    }
    function apply(name, v) {
        Quickshell.execDetached(["hyprctl", "eval", lua(name, v)])
    }
    function applyAll() {
        const o = overrides
        const exprs = Object.keys(o).filter(k => options[k]).map(k => lua(k, o[k]))
        if (exprs.length) Quickshell.execDetached(["hyprctl", "eval", exprs.join("\n")])
    }

    function refresh() {
        if (reader.running) return
        reader.command = ["sh", "-c", Object.keys(options)
            .map(k => `hyprctl getoption -j '${k}' | tr -d '\\n'; echo`).join("; ")]
        reader.running = true
    }

    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                const nv = {}
                for (const line of text.trim().split("\n")) {
                    try {
                        const j = JSON.parse(line)
                        // gaps come back as "css": "5 5 5 5" (top right bottom left)
                        const v = j.int ?? j.float ?? j.bool ?? j.str
                                  ?? (j.css !== undefined ? parseFloat(String(j.css)) : undefined)
                        if (v !== undefined) nv[j.option] = v
                    } catch (e) {}
                }
                root.values = nv
            }
        }
    }

    Timer { id: reloadTimer; interval: 600; onTriggered: root.refresh() }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") { root.applyAll(); reloadTimer.restart() }
        }
    }
    Component.onCompleted: { applyAll(); refresh() }

    // Float and centre the Settings window
    readonly property string windowRule:
        'hl.window_rule({ name = "nullroot-settings", match = { title = "^NullRoot Settings$" }, float = true, center = true })'
    Process {
        running: true
        command: ["hyprctl", "eval", root.windowRule]
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") Quickshell.execDetached(["hyprctl", "eval", root.windowRule])
        }
    }
}
