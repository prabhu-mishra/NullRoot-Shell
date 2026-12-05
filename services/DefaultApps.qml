pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Default apps (scripts/defaults.py): which app opens links, folders,
// videos…, plus your terminal and AI agent. Read by Settings → Default apps.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/defaults.py"
    readonly property string nrOpen: Quickshell.shellDir + "/scripts/nr-open"
    property var categories: []
    property bool loaded: false
    property bool busy: false

    function scan() { if (!reader.running) reader.running = true }
    function set(category, app) {
        // show it straight away; the scan afterwards confirms
        categories = categories.map(c => c.id !== category ? c : Object.assign({}, c, {
            current: app, currentName: (c.apps.find(a => a.id === app) ?? { name: app }).name
        }))
        busy = true
        writer.command = ["python3", tool, "set", category, app]
        writer.running = true
    }
    function open(role) { Quickshell.execDetached([nrOpen, role]) }
    function install(pkg) {
        Quickshell.execDetached([nrOpen, "terminal", "-e", "sh", "-c",
            "sudo pacman -S --needed " + pkg + "; echo; read -p 'Press Enter to close' _"])
        rescanSoon.restart()
    }

    Process {
        id: reader
        command: ["python3", root.tool, "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.categories = JSON.parse(text).categories; root.loaded = true }
                catch (e) { console.warn("DefaultApps:", e) }
            }
        }
    }
    Process {
        id: writer
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("DefaultApps:", text.trim()) }
        onExited: { root.busy = false; root.scan() }
    }
    // after an install, look again for a while so the new app shows up by itself
    Timer { id: rescanSoon; interval: 4000; repeat: true; property int n: 0
        onTriggered: { root.scan(); if (++n > 30) { n = 0; stop() } } }
}
