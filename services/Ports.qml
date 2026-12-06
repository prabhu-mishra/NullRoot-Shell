pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Your listening ports and dev servers (modules/controlcenter/PortsPage.qml, scripts/ports.py):
// what runs where, open it, open it on your phone, stop it, free a port.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/ports.py"
    property bool loaded: false
    property var ports: []
    property string ip: ""
    property bool canQr: false
    property bool watching: false
    property string msg: ""
    property bool msgOk: true
    property string qrPng: ""
    property string qrFor: ""
    property int qrStamp: 0
    readonly property var dev: ports.filter(p => p.dev)
    readonly property var other: ports.filter(p => !p.dev)

    function refresh() { if (!reader.running) reader.running = true }
    Timer { interval: root.watching ? 2500 : 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: reader
        command: ["python3", "-I", root.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const s = JSON.parse(text); root.ports = s.ports; root.ip = s.ip; root.canQr = s.qr } catch (e) {}
                root.loaded = true
            }
        }
    }

    function act(args) {
        if (worker.running) return
        msg = ""
        worker.command = ["python3", "-I", tool].concat(args)
        worker.running = true
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try { const r = JSON.parse(text); root.msg = r.msg; root.msgOk = r.ok } catch (e) {}
                root.refresh()
            }
        }
    }
    function stop(pid) { act(["stop", String(pid)]) }
    function kill(pid) { act(["kill", String(pid)]) }
    function free(port) { act(["free", String(port)]) }
    function open(url) { Quickshell.execDetached(["xdg-open", url]) }
    function copy(url) { Quickshell.execDetached(["wl-copy", url]); msg = "Copied " + url; msgOk = true }
    function editor(dir) { Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "editor", dir]) }
    function files(dir) { Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "files", dir]) }

    // a QR to open it on your phone (same Wi-Fi)
    function qr(url) {
        if (qrFor === url) { qrFor = ""; return }
        qrMaker.url = url
        qrMaker.running = true
    }
    Process {
        id: qrMaker
        property string url
        command: ["python3", "-I", root.tool, "qr", url]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text)
                    if (r.ok) { root.qrStamp++; root.qrPng = r.png; root.qrFor = qrMaker.url }
                    else { root.msg = r.msg; root.msgOk = false }
                } catch (e) {}
            }
        }
    }
}
