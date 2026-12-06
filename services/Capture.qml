pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Screenshots (scripts/capture.sh) and screen recording (wf-recorder).
// Print opens the capture bar; Shift+Print snaps a region straight away.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/capture.sh"
    readonly property string shotDir: Config.o.captureDir || (Quickshell.env("HOME") + "/Pictures/Screenshots")
    readonly property string videoDir: Config.o.captureDir || (Quickshell.env("HOME") + "/Videos/Recordings")
    property bool canRecord: false
    property bool canEdit: false
    property int delay: 0
    // the screenshot card (modules/capture/ShotCard.qml)
    property string lastShot: ""
    property int shotTick: 0
    function shown(f) { lastShot = f; shotTick++ }

    function shot(mode, edit) {
        Ui.close()
        Quickshell.execDetached({ command: ["sh", tool, "shot", mode, String(delay)].concat(edit ? ["edit"] : []),
                                  environment: { NR_SHOT_DIR: shotDir } })
    }

    // ── recording ──
    property bool recording: rec.running
    property real startedAt: 0
    property string file: ""
    property bool pickingArea: false
    function record(mode) {
        if (recording) { stop(); return }
        if (!canRecord) { Quickshell.execDetached(["notify-send", "-a", "NullRoot", "Screen recording needs wf-recorder", "sudo pacman -S wf-recorder"]); return }
        Ui.close()
        pickingArea = true
        picker.command = ["sh", "-c", 'sleep 0.35; sh "$0" area "$1"', tool, mode]
        picker.running = true
    }
    function stop() { if (rec.running) rec.signal(2) }      // SIGINT: wf-recorder finishes the file

    Process {
        id: picker
        stdout: StdioCollector {
            onStreamFinished: {
                root.pickingArea = false
                const g = text.trim()
                if (!g) return
                const stamp = new Date().toISOString().slice(0, 19).replace("T", "_").replace(/:/g, "-")
                root.file = root.videoDir + "/Recording_" + stamp + ".mp4"
                const geo = g.startsWith("@") ? ["-o", g.slice(1)] : ["-g", g]
                rec.command = ["sh", "-c", 'mkdir -p "$1" && shift && exec wf-recorder "$@"', "sh", root.videoDir]
                              .concat(geo, Config.o.recordAudio ? ["--audio"] : [], ["-f", root.file])
                root.startedAt = Date.now()
                rec.running = true
            }
        }
    }
    Process {
        id: rec
        onExited: code => {
            Quickshell.execDetached(["sh", "-c", '[ -s "$1" ] || exit; a=$(notify-send -a Recording -A open=Open -A folder="Show in folder" --wait "Recording saved" "${1##*/}"); case "$a" in open) xdg-open "$1";; folder) xdg-open "${1%/*}";; esac', "sh", root.file])
        }
    }
    // elapsed time for the bar, updated every second while recording
    property int elapsed: 0
    Timer { interval: 1000; running: root.recording; repeat: true; triggeredOnStart: true; onTriggered: root.elapsed = Math.floor((Date.now() - root.startedAt) / 1000) }
    function clock(s) { return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }

    Process {
        running: true
        command: ["sh", "-c", "command -v wf-recorder >/dev/null && echo rec; command -v satty >/dev/null && echo edit"]
        stdout: StdioCollector { onStreamFinished: { root.canRecord = text.includes("rec"); root.canEdit = text.includes("edit") } }
    }
}
