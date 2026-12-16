pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../config"

// Battery details straight from /sys/class/power_supply/BAT*:
// health (full capacity vs design), cycles, power draw, and the charge limit.
// The limit needs write access once: scripts/battery-setup.sh (udev rule).
Singleton {
    id: root

    property bool present: false
    property string path: ""
    property real capacity: 0            // %
    property string status: ""
    property real energyNow: 0           // Wh
    property real energyFull: 0          // Wh, what it holds today
    property real energyDesign: 0        // Wh, when new
    property int cycles: 0               // 0 = not reported
    property real powerNow: 0            // W
    property real voltage: 0             // V
    property string model: ""
    property string maker: ""
    property bool limitSupported: false
    property bool limitWritable: false
    property int limit: 100              // current charge_control_end_threshold

    readonly property real health: energyDesign > 0 ? Math.min(1, energyFull / energyDesign) : 0
    readonly property string healthLabel: health >= 0.9 ? "Excellent" : health >= 0.8 ? "Good"
                                        : health >= 0.65 ? "Fair" : "Worn"

    // Read often while someone is looking, rarely otherwise
    readonly property bool watching: Ui.settingsOpen || Ui.panel === "cc"
    Timer {
        interval: root.watching ? 3000 : 60000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.refresh()
    }
    function refresh() { if (!reader.running) reader.running = true }

    Process {
        id: reader
        command: ["sh", "-c",
            "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); [ -n \"$b\" ] || exit 0; echo \"path=$b\"; " +
            "for f in capacity status energy_now energy_full energy_full_design charge_now charge_full charge_full_design " +
            "cycle_count power_now current_now voltage_now model_name manufacturer charge_control_end_threshold; do " +
            "[ -r \"$b/$f\" ] && echo \"$f=$(cat \"$b/$f\" 2>/dev/null)\"; done; " +
            "[ -w \"$b/charge_control_end_threshold\" ] && echo writable=1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {}
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) v[l.slice(0, i)] = l.slice(i + 1).trim() }
                root.present = !!v.path
                if (!root.present) return
                root.path = v.path
                const n = k => parseFloat(v[k] ?? "0") || 0
                const volts = n("voltage_now") / 1e6
                root.voltage = volts
                // Some batteries report charge (µAh) instead of energy (µWh)
                const wh = (e, c) => v[e] !== undefined ? n(e) / 1e6 : n(c) / 1e6 * volts
                root.energyNow = wh("energy_now", "charge_now")
                root.energyFull = wh("energy_full", "charge_full")
                root.energyDesign = wh("energy_full_design", "charge_full_design")
                root.powerNow = v.power_now !== undefined ? n("power_now") / 1e6 : n("current_now") / 1e6 * volts
                root.capacity = n("capacity")
                root.status = v.status ?? ""
                root.cycles = Math.round(n("cycle_count"))
                root.model = v.model_name ?? ""
                root.maker = v.manufacturer ?? ""
                root.limitSupported = v.charge_control_end_threshold !== undefined
                root.limit = root.limitSupported ? Math.round(n("charge_control_end_threshold")) : 100
                root.limitWritable = v.writable === "1"
                // Laptops forget the limit when they're off: put the saved one back.
                // Not just once: after a boot the file can become writable later
                // (the udev rule runs again when the charger goes in or out).
                if (root.limit === Config.o.chargeLimit) root.tries = 0
                else if (root.limitWritable && Config.o.chargeLimit > 0 && root.tries < 5) {
                    root.tries++
                    root.write(Config.o.chargeLimit)
                }
            }
        }
    }
    property int tries: 0                // a battery that won't take the value isn't asked forever
    // the charger went in or out: look again once udev is done
    Connections { target: UPower; function onOnBatteryChanged() { root.tries = 0; settle.restart() } }
    Timer { id: settle; interval: 1500; onTriggered: root.refresh() }

    function setLimit(pct) {
        Config.set("chargeLimit", pct)
        tries = 0
        write(pct)
    }
    function write(pct) {
        if (!limitWritable || !path) return
        writer.command = ["sh", "-c", `echo ${Math.round(pct)} > "${path}/charge_control_end_threshold"`]
        writer.running = true
    }
    Process {
        id: writer
        onExited: root.refresh()
    }
}
