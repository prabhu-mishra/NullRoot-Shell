pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// "Our Moments": Momo's little journal. Your notes, plus milestones she
// saves herself (finished tasks, focus sessions). ~/.local/state/nullroot/momo/journal.json
Singleton {
    id: root
    readonly property var entries: (data.entries ?? []).slice().sort((a, b) => b.at - a.at)
    function add(text, kind) {
        text = String(text ?? "").trim().slice(0, 1000)
        if (!text) return
        data.entries = (data.entries ?? []).concat([{ id: Date.now().toString(36), text: text, kind: kind ?? "note", at: Date.now() }]).slice(-500)
        saveTimer.restart()
    }
    function remove(id) { data.entries = (data.entries ?? []).filter(e => e.id !== id); saveTimer.restart() }
    function when(ms) {
        const d = new Date(ms), days = Math.floor((new Date().setHours(0, 0, 0, 0) - new Date(ms).setHours(0, 0, 0, 0)) / 86400000)
        return (days === 0 ? "Today" : days === 1 ? "Yesterday" : Qt.formatDate(d, "d MMM yyyy")) + ", " + Qt.formatTime(d, "hh:mm")
    }
    Timer { id: saveTimer; interval: 300; onTriggered: file.writeAdapter() }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/nullroot/momo/journal.json"
        blockLoading: true
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter { id: data; property var entries: [] }
    }
}
