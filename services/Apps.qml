pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// App search + launch. Remembers how often each app is launched so the
// ones you use most rise to the top (persisted in the shell's state dir).
Singleton {
    id: root

    readonly property bool launcherOpen: Ui.panel === "launcher"
    // your default terminal (NullRoot Settings → Default apps)
    readonly property string nrOpen: Quickshell.shellDir + "/scripts/nr-open"

    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)

    function launchCount(e) { return usage.counts[e.id] ?? 0 }

    function score(e, q) {
        const name = e.name.toLowerCase()
        if (name === q) return 1000
        if (name.startsWith(q)) return 800
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 600
        if (name.includes(q)) return 400
        const extra = [e.genericName, e.comment, (e.keywords || []).join(" "), e.id]
            .join(" ").toLowerCase()
        if (extra.includes(q)) return 200
        // subsequence fuzzy match: "ffx" -> "firefox"
        let i = 0
        for (const ch of name) if (ch === q[i]) i++
        return i === q.length ? 100 : -1
    }

    function query(text) {
        const q = text.trim().toLowerCase()
        return all
            .map(e => ({ e, s: q === "" ? 0 : score(e, q) }))
            .filter(x => x.s >= 0)
            .sort((a, b) => (b.s + Math.min(launchCount(b.e), 50) * 4)
                          - (a.s + Math.min(launchCount(a.e), 50) * 4)
                          || a.e.name.localeCompare(b.e.name))
            .map(x => x.e)
    }

    function launch(e) {
        if (!e) return
        if (e._plugin) { Plugins.run(e); Ui.close(); return }
        if (e._extra) { Ui.close(); e.run(); return }
        const c = Object.assign({}, usage.counts)
        c[e.id] = (c[e.id] ?? 0) + 1
        usage.counts = c
        usageFile.writeAdapter()
        if (e.runInTerminal) Quickshell.execDetached([nrOpen, "terminal", "-e", ...e.command])
        else if (Quickshell.env("QT_SCALE_FACTOR")) {      // the shell's own size stays with the shell
            starter.command = e.command
            starter.workingDirectory = e.workingDirectory || Quickshell.env("HOME")
            starter.startDetached()
        }
        else e.execute()
        Ui.close()
    }

    Process {
        id: starter
        environment: ({ QT_SCALE_FACTOR: null })
    }

    FileView {
        id: usageFile
        path: Quickshell.statePath("apps.json")
        blockLoading: true
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: usage
            property var counts: ({})
        }
    }
}
