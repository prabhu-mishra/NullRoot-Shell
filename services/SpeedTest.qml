pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Internet speed test (scripts/speedtest.py): live download/upload for the
// dials, ping and jitter, and the last results.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/speedtest.py"

    property bool running: false
    property string phase: "idle"        // idle | ping | download | upload | done | error
    property real download: 0            // Mbps (live while testing, final after)
    property real upload: 0
    property real ping: 0
    property real jitter: 0
    property real progress: 0            // of the current phase, 0..1
    property string server: ""
    property string error: ""
    readonly property var history: (hist.loaded ? JSON.parse(hist.text() || "[]") : []).slice().reverse()
    readonly property var last: history[0] ?? null

    function start() {
        if (running) return
        download = 0; upload = 0; ping = 0; jitter = 0; progress = 0; error = ""
        phase = "ping"
        proc.running = true
    }
    function stop() { proc.running = false; phase = "idle" }

    Process {
        id: proc
        command: ["python3", root.tool]
        onRunningChanged: root.running = running
        onExited: code => { if (code !== 0 && root.phase !== "error" && root.phase !== "idle") { root.phase = "error"; if (!root.error) root.error = "The test stopped unexpectedly." } hist.reload() }
        stdout: SplitParser {
            onRead: line => {
                let d
                try { d = JSON.parse(line) } catch (e) { return }
                if (d.phase === "error") { root.phase = "error"; root.error = d.message; return }
                root.phase = d.phase
                if (d.phase === "ping") { root.ping = d.ping; root.jitter = d.jitter; root.server = d.server || "" }
                else if (d.phase === "download") { root.download = d.mbps; root.progress = d.progress }
                else if (d.phase === "upload") { root.upload = d.mbps; root.progress = d.progress }
                else if (d.phase === "done") { root.download = d.download; root.upload = d.upload; root.progress = 1 }
            }
        }
    }

    FileView {
        id: hist
        path: Quickshell.env("HOME") + "/.local/state/nullroot/speedtest.json"
        printErrors: false
    }
}
