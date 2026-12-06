pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Your accounts in one place (modules/settings/pages/AccountsPage.qml, scripts/accounts.py):
// Google Drives through rclone (mounted at ~/Drives/<name>, back after every
// boot with no login), Claude Code profiles, GitHub accounts, and which git
// name and email a folder commits with.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/accounts.py"

    property bool loaded: false
    property string rclone: ""
    property var drives: []
    property var claude: ({ installed: false, profiles: [] })
    property var github: ({ installed: false, accounts: [] })
    property var git: ({ name: "", email: "", rules: [] })
    property var about: ({})                    // drive name → { used, total }
    property string msg: ""
    property bool msgOk: true
    property bool watching: false               // the page is open
    readonly property var mountedDrives: drives.filter(d => d.mounted)

    function refresh() { if (!reader.running) reader.running = true }
    Timer { interval: root.watching ? 4000 : 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: reader
        command: ["python3", "-I", root.tool, "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text)
                    root.rclone = s.rclone; root.drives = s.drives
                    root.claude = s.claude; root.github = s.github; root.git = s.git
                } catch (e) {}
                root.loaded = true
            }
        }
    }

    // run accounts.py and show what it said
    property var queue: []
    function act(args) { queue = queue.concat([args]); next() }
    function next() {
        if (worker.running || !queue.length) return
        msg = ""
        worker.command = ["python3", "-I", tool].concat(queue[0])
        queue = queue.slice(1)
        worker.running = true
    }
    readonly property bool busy: worker.running
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try { const r = JSON.parse(text); if (r.msg) { root.msg = r.msg; root.msgOk = r.ok } } catch (e) {}
                root.refresh()
                root.next()
            }
        }
    }

    // space used, asked for when the page opens (it goes over the network)
    function askAbout(name) {
        const p = aboutComp.createObject(root, { name: name })
        p.running = true
    }
    Component {
        id: aboutComp
        Process {
            id: ap
            property string name
            command: ["python3", "-I", root.tool, "drive-about", name]
            stdout: StdioCollector {
                onStreamFinished: {
                    try { const r = JSON.parse(text); if (r.ok) { const a = Object.assign({}, root.about); a[ap.name] = r; root.about = a } } catch (e) {}
                    ap.destroy()
                }
            }
        }
    }

    function addDrive(name) { act(["drive-add", name]) }
    function driveOn(name, on) { act([on ? "drive-on" : "drive-off", name]) }
    function removeDrive(name) { act(["drive-remove", name]) }
    function openDrive(name) { Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "files", Quickshell.env("HOME") + "/Drives/" + name]) }
    function addBackup(name) { picker.target = name; picker.running = true }
    function removeBackup(name, folder) { act(["drive-backup-remove", name, folder]) }
    function backupNow() { act(["backup"]) }
    Process {
        id: picker
        property string target: ""
        command: ["sh", Quickshell.shellDir + "/scripts/phones.sh", "pickdir", "Copy this folder to Google Drive"]
        stdout: StdioCollector { onStreamFinished: { const f = text.trim().split("\n")[0]; if (f) root.act(["drive-backup-add", picker.target, f]) } }
    }

    function addClaude(name) { act(["claude-add", name]) }
    function removeClaude(id) { act(["claude-remove", id]) }
    function openClaude(id) { Quickshell.execDetached(["python3", "-I", tool, "claude-open", id]) }

    function ghSwitch(user) { act(["gh-switch", user]) }
    function ghAdd() { act(["gh-add"]) }
    function ghRemove(user) { act(["gh-remove", user]) }

    function setGitGlobal(name, email) { act(["git-global", name, email]) }
    function addGitRule(folder, name, email) { act(["git-rule-add", folder, name, email]) }
    function removeGitRule(folder) { act(["git-rule-remove", folder]) }

    function installRclone() { DefaultApps.install("rclone") }

    // drives off while the screen is locked, if you want that
    Connections {
        target: LockState
        function onLockedChanged() {
            if (!Config.o.drivesLockOff || !root.drives.some(d => d.on)) return
            Quickshell.execDetached(["python3", "-I", root.tool, LockState.locked ? "drives-stop" : "drives-start"])
        }
    }
}
