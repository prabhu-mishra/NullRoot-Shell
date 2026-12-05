pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// NetworkManager state via nmcli. `nmcli monitor` pushes change events.
Singleton {
    id: root
    property string kind: "none"     // wifi | ethernet | none
    property string name: ""
    property int signal: 0
    property bool wifiEnabled: true

    readonly property string icon: kind === "ethernet" ? "lan"
        : kind === "wifi" ? (signal > 75 ? "signal_wifi_4_bar"
                           : signal > 50 ? "network_wifi_3_bar"
                           : signal > 25 ? "network_wifi_2_bar" : "network_wifi_1_bar")
        : wifiEnabled ? "signal_wifi_0_bar" : "signal_wifi_off"

    // Wi-Fi networks for the control centre: [{ ssid, signal, secure, active, known }]
    property var networks: []
    property bool scanning: false
    property string connecting: ""        // ssid being joined
    property string error: ""             // last failed join, shown under the list

    function refresh() { if (!query.running) query.running = true }
    function scan() {
        if (scanProc.running) return
        scanning = true
        scanProc.running = true
    }
    function join(ssid, password) {
        if (joinProc.running) return
        error = ""
        connecting = ssid
        const n = networks.find(w => w.ssid === ssid)
        joinProc.command = n?.known && !password ? ["nmcli", "connection", "up", "id", ssid]
            : password ? ["nmcli", "device", "wifi", "connect", ssid, "password", password]
            : ["nmcli", "device", "wifi", "connect", ssid]
        joinProc.running = true
    }
    function leave(ssid) {
        Quickshell.execDetached(["nmcli", "connection", "down", "id", ssid])
    }

    Process {
        id: scanProc
        command: ["sh", "-c",
            "nmcli -t -f NAME,TYPE connection show | grep ':802-11-wireless$' | sed 's/:802-11-wireless$//'; echo '--'; " +
            "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [knownPart, listPart] = text.split(/^--$/m)
                const known = (knownPart || "").split("\n").filter(Boolean)
                const seen = {}
                const list = []
                for (const line of (listPart || "").split("\n")) {
                    // IN-USE:SIGNAL:SECURITY:SSID (SSID may contain escaped colons)
                    const m = line.match(/^([* ]?):(\d+):((?:[^:\\]|\\.)*):(.*)$/)
                    if (!m) continue
                    const ssid = m[4].replace(/\\:/g, ":")
                    if (!ssid) continue
                    const active = m[1] === "*"
                    if (seen[ssid] && !active) continue
                    seen[ssid] = true
                    list.push({ ssid, signal: parseInt(m[2]), secure: m[3] !== "" && m[3] !== "--",
                                active, known: known.includes(ssid) })
                }
                list.sort((a, b) => (b.active - a.active) || (b.known - a.known) || (b.signal - a.signal))
                root.networks = list.filter((n, i) => list.findIndex(o => o.ssid === n.ssid) === i)
                root.scanning = false
            }
        }
    }
    Process {
        id: joinProc
        stderr: StdioCollector { id: joinErr }
        onExited: code => {
            if (code !== 0) root.error = (joinErr.text.trim().split("\n").pop() || "Couldn't connect").replace(/^Error: /, "")
            root.connecting = ""
            root.refresh()
            root.scan()
        }
    }
    function signalIcon(sig) {
        return sig > 75 ? "signal_wifi_4_bar" : sig > 50 ? "network_wifi_3_bar"
             : sig > 25 ? "network_wifi_2_bar" : "network_wifi_1_bar"
    }
    function setWifi(on) {
        wifiEnabled = on
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"])
    }

    Process {
        id: query
        command: ["sh", "-c",
            "nmcli -t -f WIFI radio; " +
            "nmcli -t -f TYPE,STATE,CONNECTION device | grep ':connected:' | head -1; " +
            "nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no 2>/dev/null | grep '^\\*' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                root.wifiEnabled = (lines[0] || "") === "enabled"
                const dev = (lines[1] || "").split(":")
                if (dev.length >= 3 && dev[1] === "connected") {
                    root.kind = dev[0] === "wifi" ? "wifi" : dev[0] === "ethernet" ? "ethernet" : dev[0]
                    root.name = dev.slice(2).join(":")
                } else {
                    root.kind = "none"; root.name = ""
                }
                const w = (lines[2] || "").split(":")
                root.signal = w.length >= 2 ? parseInt(w[1]) || 0 : 0
            }
        }
    }
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: _ => debounce.restart() }
    }
    Timer { id: debounce; interval: 400; onTriggered: root.refresh() }
    Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
