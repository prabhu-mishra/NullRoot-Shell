pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen backlight through brightnessctl (works without root via logind).
// Laptops can expose several backlights and only one of them really moves
// the panel, so pick it on purpose: real hardware ("raw": nvidia_0,
// intel_backlight, amdgpu_bl0) before "platform" before "firmware"
// (e.g. nvidia_wmi_ec_backlight, which does nothing on some ASUS laptops).
Singleton {
    id: root
    property real value: 0.5          // 0..1
    property string device: ""        // chosen /sys/class/backlight/<device>
    property var devices: []          // [{ name, type }]
    signal changed()

    function set(v) {
        v = Math.max(0.01, Math.min(1, v))
        value = v
        Quickshell.execDetached(["brightnessctl", "-q", ...(device ? ["-d", device] : []), "set", Math.round(v * 100) + "%"])
        changed()
    }
    function step(d) { set(value + d) }
    function refresh() { if (!find.running) find.running = true }

    Process {
        id: find
        running: true
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -e \"$d/type\" ] && echo \"$(basename $d) $(cat $d/type) $(cat $d/brightness) $(cat $d/max_brightness)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rank = { raw: 0, platform: 1, firmware: 2 }
                const l = text.trim().split("\n").filter(s => s).map(s => {
                    const f = s.split(" ")
                    return { name: f[0], type: f[1], cur: parseInt(f[2]), max: parseInt(f[3]) }
                }).sort((a, b) => (rank[a.type] ?? 3) - (rank[b.type] ?? 3))
                root.devices = l
                if (l.length) {
                    root.device = l[0].name
                    if (l[0].max > 0) root.value = l[0].cur / l[0].max
                }
            }
        }
    }
}
