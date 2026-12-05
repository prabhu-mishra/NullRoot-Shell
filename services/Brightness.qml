pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen backlight through brightnessctl (works without root via logind).
Singleton {
    id: root
    property real value: 0.5          // 0..1
    signal changed()

    function set(v) {
        v = Math.max(0.01, Math.min(1, v))
        value = v
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"])
        changed()
    }
    function step(d) { set(value + d) }
    function refresh() { if (!query.running) query.running = true }

    Process {
        id: query
        running: true
        command: ["brightnessctl", "-m", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",")
                if (f.length >= 4) root.value = parseInt(f[3]) / 100
            }
        }
    }
}
