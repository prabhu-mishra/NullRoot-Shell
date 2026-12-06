pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Other cities' times for the clock popup. Config.o.worldClocks is a list of
// time zones ("America/New_York"); offsets come from `date` (it knows the
// daylight-saving rules) and are re-read every half hour.
Singleton {
    id: root
    readonly property var zones: Config.o.worldClocks ?? []
    property var offsets: ({})          // zone -> minutes east of UTC
    property var all: []                // every zone the system knows
    property real now: Date.now()
    Timer { interval: 15000; running: root.zones.length > 0; repeat: true; triggeredOnStart: true; onTriggered: root.now = Date.now() }
    Timer { interval: 1800000; running: root.zones.length > 0; repeat: true; onTriggered: root.read() }
    onZonesChanged: read()
    Component.onCompleted: read()

    function city(z) { return z.split("/").pop().replace(/_/g, " ") }
    function read() {
        if (!zones.length || reader.running) return
        reader.command = ["sh", "-c", 'for z; do printf "%s %s\\n" "$z" "$(TZ="$z" date +%z)"; done', "sh"].concat(zones)
        reader.running = true
    }
    // the time there, as a Date whose UTC fields are the local ones
    function at(z) { now; const o = offsets[z]; return o === undefined ? null : new Date(Date.now() + o * 60000) }
    function label(z) {
        const d = at(z); if (!d) return "…"
        const h = d.getUTCHours(), m = String(d.getUTCMinutes()).padStart(2, "0")
        return Config.o.clock24h ? String(h).padStart(2, "0") + ":" + m : ((h % 12) || 12) + ":" + m + (h < 12 ? " AM" : " PM")
    }
    // "+5:30 h" / "Tomorrow" compared with here
    function diff(z) {
        const o = offsets[z]; if (o === undefined) return ""
        const here = -new Date().getTimezoneOffset(), d = o - here
        const there = at(z), local = new Date()
        const dayThere = Date.UTC(there.getUTCFullYear(), there.getUTCMonth(), there.getUTCDate())
        const dayHere = Date.UTC(local.getFullYear(), local.getMonth(), local.getDate())
        const day = dayThere > dayHere ? "Tomorrow, " : dayThere < dayHere ? "Yesterday, " : "Today, "
        if (d === 0) return day + "same time"
        const a = Math.abs(d)
        return day + (d > 0 ? "+" : "−") + Math.floor(a / 60) + (a % 60 ? ":" + String(a % 60).padStart(2, "0") : "") + " h"
    }
    function add(z) { if (!zones.includes(z)) Config.set("worldClocks", zones.concat([z])) }
    function remove(z) { Config.set("worldClocks", zones.filter(x => x !== z)) }
    function loadAll() { if (!all.length) lister.running = true }

    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.trim().split("\n")) {
                    const m = l.match(/^(\S+) ([+-])(\d\d)(\d\d)$/)
                    if (m) o[m[1]] = (m[2] === "-" ? -1 : 1) * (Number(m[3]) * 60 + Number(m[4]))
                }
                root.offsets = o
            }
        }
    }
    Process { id: lister; command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: root.all = text.trim().split("\n").filter(z => z.includes("/")) } }
}
