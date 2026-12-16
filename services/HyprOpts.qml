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
    // ── Display scale (Settings → Display) ──
    // Monitors as Hyprland reports them: [{ name, width, height, refreshRate, x, y, scale }]
    property var monitors: []

    // Hyprland only takes scales that give a whole-pixel desktop, so 1.3 on a
    // 1920×1080 panel becomes 1.333 (1440×810). Find the nearest one.
    function cleanScale(w, h, target) {
        let best = target, bestDiff = 1e9
        for (let k = 120; k <= 480; k++) {          // steps of 1/120
            const s = k / 120
            const lw = w / s, lh = h / s
            if (Math.abs(lw - Math.round(lw)) > 0.01 || Math.abs(lh - Math.round(lh)) > 0.01) continue
            const d = Math.abs(s - target)
            if (d < bestDiff) { bestDiff = d; best = s }
        }
        return best
    }
    // the sizes this screen can really take, for Settings → Display. Some panels
    // (1366 × 768) have no whole-pixel scale between 1x and 2x at all, so asking
    // for 1.2x there used to quietly give 1x. Only ones that leave a desktop at
    // least 1000 px wide, and each once.
    function scaleChoices(m) {
        if (!m) return [1]
        const out = []
        for (const t of [1, 1.2, 1.25, 1.333, 1.5, 1.6, 1.75, 2, 2.5, 3]) {
            const s = Math.round(cleanScale(m.width, m.height, t) * 1000) / 1000
            if (Math.abs(s - t) > 0.1 || m.width / s < 1000 || out.includes(s)) continue
            out.push(s)
        }
        return out.length ? out : [1]
    }
    function logicalSize(m, target) {
        const s = cleanScale(m.width, m.height, target)
        return Math.round(m.width / s) + " × " + Math.round(m.height / s)
    }
    function setScale(target) {
        Config.set("displayScale", target)
        if (target > 0) applyScale(target)
        else { Quickshell.execDetached(["hyprctl", "reload"]); reloadTimer.restart() }
    }
    function applyScale(target) {
        if (!(target > 0)) return
        const exprs = monitors.map(m => {
            const s = Math.round(cleanScale(m.width, m.height, target) * 1e6) / 1e6
            return `hl.monitor({ output = "${m.name}", mode = "${m.width}x${m.height}@${m.refreshRate.toFixed(3)}", position = "${m.x}x${m.y}", scale = ${s} })`
        })
        if (exprs.length) Quickshell.execDetached(["hyprctl", "eval", exprs.join("\n")])
        monitorTimer.restart()
    }
    Timer { id: monitorTimer; interval: 800; onTriggered: monitorReader.running = true }
    Process {
        id: monitorReader
        running: true
        command: ["hyprctl", "monitors", "-j"]
        property bool first: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text).map(m => ({ name: m.name, width: m.width, height: m.height,
                        refreshRate: m.refreshRate, x: m.x, y: m.y, scale: m.scale }))
                } catch (e) { return }
                if (monitorReader.first) { monitorReader.first = false; root.applyScale(Config.o.displayScale) }
            }
        }
    }

    // ── Focus border: wallpaper colours, optionally turning around the window ──
    function rgba(c, a) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2)
        return `"rgba(${h(c.r)}${h(c.g)}${h(c.b)}${a})"`
    }
    readonly property string borderSig: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.outlineVariant,
        Config.o.borderStyle, Config.o.borderSpeed, Config.o.focusGlow].join("|")
    onBorderSigChanged: borderTimer.restart()
    Timer { id: borderTimer; interval: 150; onTriggered: root.applyBorder() }
    function applyBorder() {
        const p = Theme.primary, s = Theme.secondary, t = Theme.tertiary
        const style = Config.o.borderStyle
        const colors = {
            flow:  [rgba(p, "ff"), rgba(t, "ff"), rgba(s, "ff"), rgba(p, "ff")],
            comet: [rgba(p, "ff"), rgba(t, "ff"), rgba(p, "22"), rgba(p, "11")],
            still: [rgba(p, "ff"), rgba(t, "ff")],
            solid: [rgba(p, "ff")]
        }[style] ?? [rgba(p, "ff"), rgba(t, "ff")]
        const moving = style === "flow" || style === "comet"
        // Hyprland animation speed is in 100 ms steps; one full turn per borderSpeed seconds
        const speed = Math.max(10, Math.round(Config.o.borderSpeed * 10))
        const glow = Config.o.focusGlow
        const exprs = [
            `hl.config({ general = { col = { active_border = { colors = {${colors.join(", ")}}, angle = 45 }, inactive_border = ${rgba(Theme.outlineVariant, "55")} } } })`,
            `hl.animation({ leaf = "borderangle", enabled = ${moving}, speed = ${speed}, bezier = "linear", style = "loop" })`,
            glow ? `hl.config({ decoration = { shadow = { enabled = true, range = ${overrides["decoration:shadow:range"] ?? 16}, render_power = 2, color = ${rgba(p, "66")}, color_inactive = "rgba(00000044)" } } })`
                 : `hl.config({ decoration = { shadow = { range = ${overrides["decoration:shadow:range"] ?? 4}, render_power = 3, color = "rgba(1a1a1aee)", color_inactive = "rgba(1a1a1aee)" } } })`
        ]
        Quickshell.execDetached(["hyprctl", "eval", exprs.join("\n")])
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
            if (event.name === "configreloaded") {
                root.applyAll(); root.applyBorder(); reloadTimer.restart()
                if (Config.o.displayScale > 0) root.applyScale(Config.o.displayScale)
                else monitorTimer.restart()
            }
        }
    }
    Component.onCompleted: { applyAll(); refresh() }

    // Float and centre the Settings window
    // Picture-in-picture videos (Settings → Windows): floating, in a corner,
    // either following you to every workspace or staying where they opened.
    readonly property var pipSizes: ({ small: [480, 270], medium: [640, 360], large: [854, 480] })
    readonly property string pipRule: {
        const sz = pipSizes[Config.o.pipSize] ?? pipSizes.small, m = 16, top = Theme.barHeight + 8
        const c = Config.o.pipCorner
        const x = c.endsWith("l") ? String(m) : "(monitor_w-" + (sz[0] + m) + ")"
        const y = c.startsWith("t") ? String(top) : "(monitor_h-" + (sz[1] + m) + ")"
        return 'hl.window_rule({ name = "nullroot-pip", match = { title = "^(Picture.in.[Pp]icture)$" }, float = true, '
             + 'pin = ' + (Config.o.pipMode === "follow") + ', keep_aspect_ratio = true, size = "' + sz[0] + ' ' + sz[1] + '", '
             + 'move = "' + x + ' ' + y + '", no_initial_focus = true })'
    }
    readonly property string windowRule:
        'hl.window_rule({ name = "nullroot-settings", match = { title = "^NullRoot Settings$" }, float = true, center = true })\n' + pipRule
    // a setting changed: new rule, and fix any PiP that's already open
    onPipRuleChanged: pipTimer.restart()
    Timer {
        id: pipTimer
        interval: 300
        onTriggered: {
            Quickshell.execDetached(["hyprctl", "eval", root.pipRule])
            pipFix.running = true
        }
    }
    Process {
        id: pipFix
        command: ["sh", "-c", 'hyprctl clients -j | python3 -c "import json,sys; [print(c[\"address\"], int(c[\"pinned\"])) for c in json.load(sys.stdin) if c[\"title\"].lower().replace(\"-\", \" \") == \"picture in picture\"]"']
        stdout: SplitParser {
            onRead: line => {
                const [addr, pinned] = line.split(" ")
                const want = Config.o.pipMode === "follow"
                if ((pinned === "1") !== want)
                    Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.window.pin({ window = "address:' + addr + '" })'])
            }
        }
    }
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
