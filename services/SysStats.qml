pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// CPU / RAM / disk / uptime, sampled every 2 s only while `active`.
Singleton {
    id: root
    readonly property bool active: Ui.panel === "cc" || Ui.panel === "session" || Ui.settingsOpen
        || (Config.o.widgetsEnabled && Widgets.onDesktop("system") && !Widgets.hiddenByMode("system")) || Widgets.lockHas("system")
    property real cpu: 0
    property var cpuHist: []           // last 60 samples (2 min), for the System widget graph
    property var memHist: []
    property real mem: 0
    property real disk: 0
    property string memText: ""
    property string diskText: ""
    property string uptime: ""
    property var lastCpu: null

    function gib(kb) { return (kb / 1048576).toFixed(1) }

    Timer {
        interval: 2000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }

    Process {
        id: proc
        command: ["sh", "-c",
            "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; " +
            "df -Pk / | tail -1; cut -d' ' -f1 /proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                const c = l[0].trim().split(/\s+/).slice(1).map(Number)
                const idle = c[3] + (c[4] || 0)
                const total = c.reduce((a, b) => a + b, 0)
                if (root.lastCpu) {
                    const dt = total - root.lastCpu.total
                    root.cpu = dt > 0 ? 1 - (idle - root.lastCpu.idle) / dt : 0
                    root.cpuHist = root.cpuHist.concat([root.cpu]).slice(-60)
                }
                root.lastCpu = { idle, total }

                const memTotal = parseInt(l[1].split(/\s+/)[1])
                const memAvail = parseInt(l[2].split(/\s+/)[1])
                root.mem = 1 - memAvail / memTotal
                root.memHist = root.memHist.concat([root.mem]).slice(-60)
                root.memText = root.gib(memTotal - memAvail) + " / " + root.gib(memTotal) + " GiB"

                const d = l[3].trim().split(/\s+/)
                root.disk = parseInt(d[2]) / parseInt(d[1])
                root.diskText = root.gib(parseInt(d[2])) + " / " + root.gib(parseInt(d[1])) + " GiB"

                const s = Math.floor(parseFloat(l[4]))
                const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60)
                root.uptime = "up " + (h > 0 ? h + "h " : "") + m + "m"
            }
        }
    }
}
