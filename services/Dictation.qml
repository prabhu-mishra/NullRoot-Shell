pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Dictation state for the pill (modules/dictation/DictationPill.qml). scripts/dictate.sh
// does the work and reports here over IPC: listening, working, done:<text>, setup, idle.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/dictate.sh"
    property string state: "idle"
    property string text: ""
    property var info: ({})
    function set(s) {
        if (s.startsWith("done:")) { text = s.slice(5); state = "done"; fade.restart() }
        else { state = s; if (s === "setup") { fade.interval = 6000; fade.restart() } }
        if (s === "setup") check()
    }
    Timer { id: fade; interval: 2200; onTriggered: { root.state = "idle"; interval = 2200 } }
    function toggle() { Quickshell.execDetached([tool, "toggle"]) }
    function setup() {
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c",
            "bash '" + tool + "' setup; echo; read -p 'Press Enter to close' _"])
        recheck.n = 0; recheck.start()
    }
    function check() { status.running = true }
    Process { id: status; running: true; command: ["bash", root.tool, "status"]
        stdout: StdioCollector { onStreamFinished: { try { root.info = JSON.parse(text) } catch (e) {} } } }
    Timer { id: recheck; interval: 5000; repeat: true; property int n: 0
        onTriggered: { root.check(); if (++n > 60 || root.info.ready) stop() } }
}
