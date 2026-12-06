pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

// A layout per workspace: tiling (dwindle), scrolling or floating.
// Super+Shift+L cycles the focused workspace (Super+Alt+L goes back), the
// bar shows which one it is. Kept in Config.o.wsLayouts { "2": "float" } and
// put back after every Hyprland reload.
Singleton {
    id: root
    readonly property var modes: ["tile", "scroll", "float"]
    readonly property var names: ({ tile: "Tiling", scroll: "Scrolling", float: "Floating" })
    readonly property var icons: ({ tile: "dashboard", scroll: "view_week", float: "filter_none" })
    readonly property var saved: Config.o.wsLayouts ?? ({})

    function modeOf(ws) {
        const m = saved[String(ws)]
        if (m) return m
        const w = Hyprland.workspaces.values.find(x => x.id === ws)
        const tl = w?.lastIpcObject?.tiledLayout ?? ""
        return tl === "scrolling" ? "scroll" : "tile"
    }
    readonly property int current: Hyprland.focusedWorkspace?.id ?? 1
    property int tick: 0                       // re-read after changes
    readonly property string currentMode: { tick; return modeOf(current) }

    function cycle(step) {
        const ws = current
        const i = modes.indexOf(modeOf(ws))
        set(ws, modes[(i + (step ?? 1) + modes.length) % modes.length])
    }
    function set(ws, mode) {
        const s = Object.assign({}, saved)
        const was = modeOf(ws)
        s[String(ws)] = mode
        Config.set("wsLayouts", s)
        apply(ws, mode, was)
        tick++
        // the bar icon shows it (modules/bar/modules/Workspaces.qml)
    }

    // Lua handles live in globals so a change replaces the old rule
    function apply(ws, mode, was) {
        const k = String(ws)
        const layout = mode === "scroll" ? "scrolling" : "dwindle"
        const lua = "NR_WSL = NR_WSL or {}; NR_WSF = NR_WSF or {}; "
            + `if NR_WSL["${k}"] then NR_WSL["${k}"]:set_enabled(false) end; `
            + `if NR_WSF["${k}"] then NR_WSF["${k}"]:set_enabled(false); NR_WSF["${k}"] = nil end; `
            + `NR_WSL["${k}"] = hl.workspace_rule({ workspace = "${k}", layout = "${layout}" }); `
            + (mode === "float" ? `NR_WSF["${k}"] = hl.window_rule({ name = "nullroot-float-ws${k}", match = { workspace = "${k}" }, float = true, size = "monitor_w*0.6 monitor_h*0.65", center = true }); ` : "")
        Quickshell.execDetached(["hyprctl", "eval", lua])
        // windows already there follow along
        if (mode === "float" || was === "float") {
            const action = mode === "float" ? "enable" : "disable"
            const wins = Hyprland.toplevels.values.filter(t => t.workspace?.id === ws)
            for (const t of wins)
                Hyprland.dispatch(`hl.dsp.window.float({ action = "${action}", window = "address:${addr(t)}" })`)
        }
    }
    function addr(t) { const a = String(t.address); return a.startsWith("0x") ? a : "0x" + a }
    function applyAll() {
        for (const k of Object.keys(saved)) apply(Number(k), saved[k], "")
        tick++
    }

    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "configreloaded") reapply.restart()
            else if (e.name === "workspacev2" || e.name === "createworkspacev2") root.tick++
        }
    }
    Timer { id: reapply; interval: 400; onTriggered: root.applyAll() }
    Component.onCompleted: reapply.restart()
}
