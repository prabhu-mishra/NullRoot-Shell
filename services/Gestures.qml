pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../config"

// Touchpad gestures (Settings → Keyboard & mouse). Added to Hyprland at start
// and after every reload; switching them off reloads Hyprland to drop them.
//   3 fingers ← →  workspaces (your hyprland.lua)   3 ↑ overview   3 ↓ control centre
//   4 fingers ← →  take the window to the previous / next workspace
//   4 ↑ launcher   4 ↓ fullscreen
Singleton {
    id: root
    readonly property string qs: "qs -p " + Quickshell.shellDir + " ipc call "
    readonly property var list: [
        { f: 3, d: "up", what: "Overview", lua: `function() hl.exec_cmd("${qs}overview toggle") end` },
        { f: 3, d: "down", what: "Control centre", lua: `function() hl.exec_cmd("${qs}controlcenter toggle") end` },
        { f: 4, d: "left", what: "Window to previous workspace", lua: `function() hl.dispatch(hl.dsp.window.move({ workspace = "r-1" })) end` },
        { f: 4, d: "right", what: "Window to next workspace", lua: `function() hl.dispatch(hl.dsp.window.move({ workspace = "r+1" })) end` },
        { f: 4, d: "up", what: "Launcher", lua: `function() hl.exec_cmd("${qs}launcher toggle") end` },
        { f: 4, d: "down", what: "Fullscreen", lua: `"fullscreen"` }
    ]
    function apply() {
        if (!Config.o.gestures) return
        const lua = list.map(g => `hl.gesture({ fingers = ${g.f}, direction = "${g.d}", action = ${g.lua} })`).join("; ")
        Quickshell.execDetached(["hyprctl", "eval", lua])
    }
    Connections {
        target: Config.o
        function onGesturesChanged() { if (Config.o.gestures) root.apply(); else Quickshell.execDetached(["hyprctl", "reload"]) }
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "configreloaded") again.restart() }
    }
    Timer { id: again; interval: 500; onTriggered: root.apply() }
    Component.onCompleted: again.restart()
}
