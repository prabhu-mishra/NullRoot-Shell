pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// The SDDM login screen (sddm/nullroot, scripts/sddm.py): installed once with
// sudo, then kept in step with your wallpaper, colours and the options in
// Settings → Lock screen → Login screen, without sudo.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/sddm.py"
    property bool loaded: false
    property bool sddm: false
    property bool installed: false
    property bool writable: false
    property string installLine: ""
    property string removeLine: ""
    property string msg: ""
    property bool msgOk: true

    function refresh() { if (!reader.running) reader.running = true }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: reader
        command: ["python3", "-I", root.tool, "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text)
                    const was = root.installed
                    root.sddm = s.sddm; root.installed = s.installed; root.writable = s.writable
                    root.installLine = s.installLine; root.removeLine = s.removeLine
                    if (s.installed && !was && root.loaded) root.sync()        // just installed: fill it in
                } catch (e) {}
                root.loaded = true
            }
        }
    }

    readonly property var options: ({
        background: Config.o.sddmBackground || "wallpaper",
        wallpaper: Wallpapers.still,
        blur: Config.o.sddmBlur,
        dim: Config.o.sddmDim,
        clock: Config.o.sddmClock,
        clock24h: Config.o.clock24h,
        seconds: Config.o.sddmSeconds,
        greeting: Config.o.sddmGreeting,
        power: Config.o.sddmPower,
        font: Config.o.fontFamily,
        colors: Quickshell.statePath("colors.json")
    })

    // keep it in step: a little after anything changes (colours land a moment after the wallpaper)
    onOptionsChanged: if (installed) later.restart()
    Connections { target: Theme; function onPrimaryChanged() { if (root.installed) later.restart() } }
    Timer { id: later; interval: 4000; onTriggered: root.sync() }

    function sync() { run(["sync", JSON.stringify(options)]) }
    function test() { run(["test", JSON.stringify(options)]) }
    function install() {
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c",
            "echo 'Installing the NullRoot login screen (needs your password once):'; echo; " + installLine + "; echo; read -p 'Press Enter to close' _"])
        checkSoon.restart()
    }
    function remove() {
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c",
            "echo 'Back to SDDM’s own theme (needs your password once):'; echo; " + removeLine + "; echo; read -p 'Press Enter to close' _"])
        checkSoon.restart()
    }
    // look again while the terminal is open
    Timer { id: checkSoon; interval: 3000; repeat: true; property int n: 0
            onTriggered: { root.refresh(); if (++n > 40) { stop(); n = 0 } } }

    function run(args) {
        if (worker.running) { later.restart(); return }
        worker.command = ["python3", "-I", tool].concat(args)
        worker.running = true
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: { try { const r = JSON.parse(text); root.msg = r.msg; root.msgOk = r.ok } catch (e) {} }
        }
    }
}
