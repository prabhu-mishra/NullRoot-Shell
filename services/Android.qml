pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Android devices over ADB (modules/controlcenter/AndroidPage.qml, scripts/adb.py): phones on
// USB or Wi-Fi and emulators. Mirror with scrcpy, install APKs, screenshots,
// logcat and a shell in your terminal, wireless pairing.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/adb.py"
    readonly property string nrOpen: Quickshell.shellDir + "/scripts/nr-open"

    property bool loaded: false
    property string adb: ""
    property string scrcpy: ""
    property var devices: []
    property var avds: []
    readonly property bool available: adb !== ""
    readonly property var online: devices.filter(d => d.state === "device")
    property bool watching: false                 // the page is open: look more often
    property string msg: ""                       // the last thing that happened
    property bool msgOk: true
    property string busy: ""                      // serial (or "pair") while something runs

    function refresh() { if (!reader.running) reader.running = true }
    Timer { interval: root.watching ? 3000 : 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: reader
        command: ["python3", "-I", root.tool, "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text)
                    root.adb = s.adb; root.scrcpy = s.scrcpy; root.avds = s.avds
                    const before = root.online.map(d => d.serial)
                    root.devices = s.devices
                    // a new phone came in while you weren't looking
                    if (root.loaded) for (const d of root.online)
                        if (!before.includes(d.serial) && d.kind !== "emulator")
                            Quickshell.execDetached(["notify-send", "-a", "NullRoot", "-i", "phone", d.name + " connected", "ADB over " + (d.kind === "wifi" ? "Wi-Fi" : "USB") + ". Control centre → Android"])
                } catch (e) {}
                root.loaded = true
            }
        }
    }

    // run adb.py and show what it said
    function act(serial, args) {
        if (worker.running) return
        busy = serial; msg = ""
        worker.command = ["python3", "-I", tool].concat(args)
        worker.running = true
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try { const r = JSON.parse(text); root.msg = r.msg; root.msgOk = r.ok } catch (e) { root.msg = text.trim(); root.msgOk = false }
                root.busy = ""
                root.refresh()
            }
        }
    }

    function pair(hostPort, code) { act("pair", ["pair", hostPort.trim(), code.trim()]) }
    function connect(hostPort) { act("pair", ["connect", hostPort.trim()]) }
    function disconnect(serial) { act(serial, ["disconnect", serial]) }
    function wireless(serial) { act(serial, ["wireless", serial]) }
    function shot(serial) { act(serial, ["shot", serial]) }
    function install(serial, apks) { if (apks.length) act(serial, ["install", serial].concat(apks)) }
    function emulator(avd) { act("emulator", ["emulator", avd]) }

    // in your terminal / their own window
    function mirror(serial, record) {
        const args = [scrcpy, "-s", serial, "--window-title", "Android"]
        if (record) args.push("--record", Quickshell.env("HOME") + "/Videos/android-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".mp4")
        Quickshell.execDetached(args)
    }
    function logcat(serial) {
        Quickshell.execDetached([nrOpen, "terminal", "-e", "sh", "-c",
            "echo 'Logcat: warnings and errors (Ctrl+C to stop)'; '" + adb + "' -s " + serial + " logcat -v color '*:W'; read -p 'Press Enter to close' _"])
    }
    function shell(serial) { Quickshell.execDetached([nrOpen, "terminal", "-e", adb, "-s", serial, "shell"]) }

    // APKs: pick with the file chooser
    function pickApk(serial) { picker.target = serial; picker.running = true }
    Process {
        id: picker
        property string target: ""
        command: ["sh", Quickshell.shellDir + "/scripts/phones.sh", "pick", "Install on Android"]
        stdout: StdioCollector {
            onStreamFinished: root.install(picker.target, text.trim().split("\n").filter(f => f.toLowerCase().endsWith(".apk")))
        }
    }

    function installTools() { DefaultApps.install("android-tools scrcpy qrencode") }

    // ── pair with a QR code: show it, the phone scans it, we find it and pair ──
    property string qrPng: ""             // shown while waiting
    property bool qrWaiting: false
    property int qrStamp: 0               // new picture each time (no cached image)
    function startQr() {
        if (qrMaker.running || qrWaiter.running) return
        msg = ""; qrPng = ""
        qrMaker.running = true
    }
    function cancelQr() { qrWaiter.running = false; qrWaiting = false; qrPng = "" }
    Process {
        id: qrMaker
        command: ["python3", "-I", root.tool, "qr"]
        stdout: StdioCollector {
            onStreamFinished: {
                let r = null
                try { r = JSON.parse(text) } catch (e) {}
                if (!r || !r.ok) { root.msg = r ? (r.msg === "qrencode isn't installed" ? "Install qrencode for QR pairing: sudo pacman -S qrencode" : r.msg) : "Couldn't make the code"; root.msgOk = false; return }
                root.qrStamp++
                root.qrPng = r.png
                root.qrWaiting = true
                qrWaiter.command = ["python3", "-I", root.tool, "qrwait", r.name, r.password]
                qrWaiter.running = true
            }
        }
    }
    Process {
        id: qrWaiter
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.qrWaiting) return            // cancelled
                try { const r = JSON.parse(text); root.msg = r.msg; root.msgOk = r.ok } catch (e) {}
                root.qrWaiting = false; root.qrPng = ""
                root.refresh()
            }
        }
    }
}
