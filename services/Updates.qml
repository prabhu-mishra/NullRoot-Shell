pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Pending Arch (and AUR) updates, checked every 2 hours without a password
// (scripts/updates.sh). update() opens your terminal and runs the upgrade.
Singleton {
    id: root
    property var list: []                 // [{ name, old, new, aur }]
    readonly property int count: list.length
    readonly property int aurCount: list.filter(p => p.aur).length
    property bool checking: false
    property real lastCheck: 0
    property bool updating: false
    // the shell itself has a new build (fixes "built against an older Qt")
    readonly property bool shellUpdate: list.some(p => p.name === "quickshell" || p.name === "quickshell-git")

    readonly property string helper: ["paru", "yay"].find(h => helperFound[h]) ?? ""
    property var helperFound: ({})

    function check() {
        if (!Config.o.updatesCheck || proc.running || updating) return
        checking = true
        proc.running = true
    }
    function update() {
        if (updating) return
        updating = true
        const cmd = helper ? helper + " -Syu" : "sudo pacman -Syu"
        run.command = [Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c",
                       "echo 'NullRoot: updating your system'; echo; " + cmd + "; echo; printf 'Done. Press Enter to close.'; read _"]
        run.running = true
    }

    Process {
        id: proc
        command: ["sh", Quickshell.shellDir + "/scripts/updates.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l.trim()).map(l => { try { return JSON.parse(l) } catch (e) { return null } }).filter(Boolean)
                root.checking = false
                root.lastCheck = Date.now()
            }
        }
    }
    Process {
        id: run
        onExited: { root.updating = false; root.list = []; later.restart() }
    }
    // which AUR helpers are installed (Settings → System can install one)
    function findHelpers() { helperCheck.running = true }
    Process {
        id: helperCheck
        running: true
        command: ["sh", "-c", "for h in paru yay; do command -v $h >/dev/null && echo $h; done"]
        stdout: StdioCollector { onStreamFinished: { const f = {}; text.split("\n").filter(Boolean).forEach(h => f[h] = true); root.helperFound = f } }
    }
    Timer { id: later; interval: 3000; onTriggered: root.check() }
    Timer { interval: 2 * 3600 * 1000; running: Config.o.updatesCheck; repeat: true; onTriggered: root.check() }
    Timer { interval: 45000; running: true; onTriggered: root.check() }   // first check shortly after login
    Connections { target: Config.o; function onUpdatesCheckChanged() { if (Config.o.updatesCheck) root.check(); else root.list = [] } }
}
