pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Coding agents in your terminal (Claude Code, Codex, Gemini CLI…): which are
// installed, which is the default (Super+G, the drop-down console), and the
// drop-down console itself (Super+`), a terminal on special:agent.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/defaults.py"
    property var list: []
    readonly property var current: list.find(a => a.default) ?? null

    function refresh() { reader.running = true }
    function setDefault(id) { setter.command = ["python3", "-I", tool, "set", "ai", id]; setter.running = true }
    function open(id) { Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c", id + "; exec $SHELL"]) }
    function dropdown() { Quickshell.execDetached([Quickshell.shellDir + "/scripts/dropdown.sh", "toggle"]) }
    function restartDropdown() { Quickshell.execDetached([Quickshell.shellDir + "/scripts/dropdown.sh", "restart"]) }

    Process { id: reader; running: true; command: ["python3", "-I", root.tool, "agents"]
        stdout: StdioCollector { onStreamFinished: { try { root.list = JSON.parse(text) } catch (e) {} } } }
    Process { id: setter; onExited: root.refresh() }

    // the drop-down window: floating, wide, near the top, on its own special workspace
    function rule() {
        Quickshell.execDetached(["hyprctl", "eval",
            'if NR_AGENT then NR_AGENT:set_enabled(false) end; NR_AGENT = hl.window_rule({ name = "nullroot-agent", match = { class = "nullroot-agent" }, '
            + 'float = true, size = "monitor_w*0.8 monitor_h*0.6", move = "monitor_w*0.1 monitor_h*0.06", workspace = "special:agent" })'])
    }
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "configreloaded") again.restart() } }
    Timer { id: again; interval: 600; onTriggered: root.rule() }
    Component.onCompleted: again.restart()
}
