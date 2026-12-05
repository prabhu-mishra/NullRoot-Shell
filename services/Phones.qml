pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Phones and tablets through KDE Connect (kdeconnectd does the syncing:
// notifications, clipboard, media). This adds the list, battery and actions.
Singleton {
    id: root
    readonly property string tool: decodeURIComponent(Qt.resolvedUrl("../scripts/phones.sh").toString().replace(/^file:\/\//, ""))
    property bool available: true
    property bool loaded: false
    // [{ id, name, paired, reachable, type: "phone"|"tablet"|…, battery (-1 unknown), charging }]
    property var devices: []
    readonly property var paired: devices.filter(d => d.paired)
    readonly property var connected: devices.filter(d => d.paired && d.reachable)
    readonly property var nearby: devices.filter(d => !d.paired && d.reachable)
    readonly property var main: connected.find(d => d.type === "phone") ?? connected[0] ?? null
    function find(text) {
        const q = String(text ?? "").toLowerCase()
        return connected.find(d => d.name.toLowerCase().includes(q) || d.type === q) ?? null
    }
    function icon(d) { return d?.type === "tablet" ? "tablet_android" : d?.type === "desktop" || d?.type === "laptop" ? "computer" : "smartphone" }

    // look more often while something shows them
    property bool watching: false
    Timer {
        interval: root.watching ? 8000 : 60000
        running: root.available
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    function refresh() { if (!lister.running) lister.running = true }
    function scan() { run(["kdeconnect-cli", "--refresh"]); soon.restart() }
    Timer { id: soon; interval: 2500; onTriggered: root.refresh() }

    Process {
        id: lister
        command: ["sh", root.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim()
                root.loaded = true
                if (t === "none") { root.available = false; root.devices = []; return }
                root.available = true
                root.devices = t ? t.split("\n").map(l => {
                    const f = l.split("\t")
                    const st = f[2] ?? ""
                    return { id: f[0], name: Config.o.phoneNames?.[f[0]] || f[1], model: f[1], paired: /paired/.test(st), reachable: /reachable/.test(st),
                             type: f[3] || "phone", battery: Number(f[4] ?? -1), charging: f[5] === "true" }
                }) : []
            }
        }
    }

    function rename(id, name) {
        const m = Object.assign({}, Config.o.phoneNames ?? {})
        if (name.trim()) m[id] = name.trim(); else delete m[id]
        Config.set("phoneNames", m)
        refresh()
    }
    function openUrl(id, url) { if (url) cli(id, ["--share", /^[a-z]+:\/\//i.test(url) ? url : "https://" + url]) }

    // say hi / bye when a device comes and goes (not on the first look)
    signal arrived(var d)
    signal left(var d)
    property var seen: null
    onConnectedChanged: {
        const now = connected.map(d => d.id)
        if (seen !== null) {
            for (const d of connected) if (!seen.includes(d.id)) arrived(d)
            for (const id of seen) if (!now.includes(id)) left(devices.find(d => d.id === id) ?? { id: id, name: "Device", type: "phone" })
        }
        seen = now
    }

    function run(cmd) { Quickshell.execDetached(cmd) }
    function cli(id, args) { run(["kdeconnect-cli", "-d", id].concat(args)) }
    function ring(id) { cli(id, ["--ring"]) }
    function ping(id) { cli(id, ["--ping-msg", "Hi from NullRoot 👋"]) }
    function pair(id) { cli(id, ["--pair"]); soon.restart() }
    function unpair(id) { cli(id, ["--unpair"]); soon.restart() }
    function sendText(id, text) { if (text) cli(id, ["--share-text", text]) }
    function sendFiles(id, paths) { for (const p of paths) if (p) cli(id, ["--share", p]) }
    function browse(id) { run(["sh", tool, "browse", id]) }
    function sms() { run(["kdeconnect-sms"]) }
    function install() { DefaultApps.install("kdeconnect sshfs") }

    // the clipboard's text, then send it
    function sendClipboard(id) { clipProc.target = id; clipProc.running = true }
    Process {
        id: clipProc
        property string target: ""
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector { onStreamFinished: if (text) root.sendText(clipProc.target, text) }
    }
    // pick files with the system file chooser, then send them
    function pickAndSend(id) { pickProc.target = id; pickProc.running = true }
    Process {
        id: pickProc
        property string target: ""
        command: ["sh", root.tool, "pick", "Send to phone"]
        stdout: StdioCollector {
            onStreamFinished: {
                const files = text.trim().split("\n").filter(f => f)
                root.sendFiles(pickProc.target, files)
                root.sent(files.length)
            }
        }
    }
    signal sent(int count)
}
