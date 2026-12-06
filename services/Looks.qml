pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Icon and cursor themes (scripts/looks.py, Settings → Icons & cursor):
// what's installed with pictures of each, what's in use, and themes worth
// installing. The cursor is set again each time NullRoot starts, so it
// stays after you log in.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/looks.py"
    readonly property string nrOpen: Quickshell.shellDir + "/scripts/nr-open"
    property var icons: []
    property var cursors: []
    property var catalogue: []
    property string currentIcons: ""
    property string currentCursor: ""
    property int currentSize: 24
    property bool helper: true
    property bool loaded: false
    property bool busy: false

    function scan() { if (!reader.running) reader.running = true }
    function setIcons(id) {
        currentIcons = id
        Config.set("iconTheme", id)
        run(["icons", id])
    }
    function setCursor(id, size) {
        currentCursor = id
        currentSize = size
        Config.set("cursorTheme", id)
        Config.set("cursorSize", size)
        run(["cursor", id, String(size)])
    }
    function run(args) {
        busy = true
        const p = writerComp.createObject(root, { command: ["python3", "-I", tool].concat(args) })
        p.running = true
    }
    // install a theme from the catalogue in a terminal, then look again for a while
    function install(entry) {
        cmd.entry = entry
        cmd.command = ["python3", "-I", tool, "cmd", entry.pkg].concat(entry.aur ? ["aur"] : [])
        cmd.running = true
    }

    Process {
        id: reader
        command: ["python3", "-I", root.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    root.icons = d.icons; root.cursors = d.cursors; root.catalogue = d.catalogue
                    root.currentIcons = d.current.icons; root.currentCursor = d.current.cursor; root.currentSize = d.current.size
                    root.helper = d.helper; root.loaded = true
                } catch (e) { console.warn("Looks:", e) }
            }
        }
    }
    Component {
        id: writerComp
        Process {
            id: w
            stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Looks:", text.trim()) }
            onExited: { root.busy = false; w.destroy() }
        }
    }
    Process {
        id: cmd
        property var entry: null
        stdout: StdioCollector {
            onStreamFinished: {
                const c = text.trim()
                if (!c) return
                Quickshell.execDetached([root.nrOpen, "terminal", "-e", "sh", "-c", c + "; echo; read -p 'Press Enter to close' _"])
                rescanSoon.n = 0
                rescanSoon.restart()
            }
        }
    }
    Timer { id: rescanSoon; interval: 4000; repeat: true; property int n: 0
        onTriggered: { root.scan(); if (++n > 45) { n = 0; stop() } } }

    // keep the cursor you chose after a login (Hyprland starts with its own)
    Timer {
        interval: 1500; running: true
        onTriggered: if (Config.o.cursorTheme) Quickshell.execDetached(["python3", "-I", root.tool, "cursor", Config.o.cursorTheme, String(Config.o.cursorSize)])
    }
}
