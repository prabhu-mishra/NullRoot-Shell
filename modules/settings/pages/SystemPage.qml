import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// System: keep NullRoot and Arch up to date, snapshots to roll back a bad
// update, an AUR helper and popular apps, developer tools, fingerprint.
Page {
    id: page
    title: "System"
    sub: "Normal or Developer mode, updates for NullRoot and your system, snapshots to go back when an update breaks something, developer tools and fingerprint."

    readonly property string dir: Quickshell.shellDir + "/scripts/"
    readonly property string nrOpen: dir + "nr-open"
    function inTerminal(cmd, title) {
        Quickshell.execDetached([nrOpen, "terminal", "-e", "sh", "-c",
            "echo 'NullRoot: " + title + "'; echo; " + cmd + "; echo; read -p 'Press Enter to close' _"])
        recheck.n = 0; recheck.start()
    }

    // ── state ──
    property var nr: ({})
    property var snap: ({})
    property var snaps: []
    property var dev: ({})
    property var finger: ({})
    property var hw: []
    property string nrMsg: ""

    function refresh() {
        snapStatus.running = true; devStatus.running = true; Updates.findHelpers(); appsCheck.running = true; fingerStatus.running = true; hwCheck.running = true
    }
    Component.onCompleted: { nrCheck.running = true; refresh() }
    Timer { id: recheck; interval: 5000; repeat: true; property int n: 0
        onTriggered: { page.refresh(); if (++n > 24) stop() } }

    Process { id: nrCheck; command: ["bash", page.dir + "selfupdate.sh", "check"]
        stdout: StdioCollector { onStreamFinished: { try { page.nr = JSON.parse(text) } catch (e) { page.nr = { error: "couldn't check" } } } } }
    Process {
        id: nrApply
        command: ["bash", page.dir + "selfupdate.sh", "apply"]
        stdout: StdioCollector { onStreamFinished: page.nrMsg = text.trim().split("\n").pop() }
        onExited: nrCheck.running = true
    }
    Process { id: snapStatus; command: ["bash", page.dir + "snapshots.sh", "status"]
        stdout: StdioCollector { onStreamFinished: { try { page.snap = JSON.parse(text); if (page.snap.ready) snapList.running = true } catch (e) {} } } }
    Process { id: snapList; command: ["bash", page.dir + "snapshots.sh", "list"]
        stdout: StdioCollector { onStreamFinished: {
            try { const j = JSON.parse(text); page.snaps = (j.root ?? []).filter(s => s.number > 0).reverse().slice(0, 12) } catch (e) { page.snaps = [] } } } }
    Process { id: snapDo; onExited: snapList.running = true }
    Process { id: devStatus; command: ["bash", page.dir + "devtools.sh", "status"]
        stdout: StdioCollector { onStreamFinished: { try { page.dev = JSON.parse(text) } catch (e) {} } } }
    Process {
        id: devCmd
        property string label
        stdout: StdioCollector { onStreamFinished: if (text.trim()) page.inTerminal(text.trim(), "installing " + devCmd.label) }
    }
    // popular apps from the AUR: installed if the package or its command is there
    readonly property var apps: [
        { id: "brave-origin-bin", cmd: "brave-origin", name: "Brave Origin", icon: "shield" },
        { id: "google-chrome", cmd: "google-chrome-stable", name: "Google Chrome", icon: "public" },
        { id: "visual-studio-code-bin", cmd: "", name: "VS Code", icon: "code" },
        { id: "vscodium-bin", cmd: "codium", name: "VSCodium", icon: "code_blocks" }
    ]
    property var appsHave: ({})
    Process {
        id: appsCheck
        command: ["sh", "-c", page.apps.map(a => "{ pacman -Qq " + a.id + " >/dev/null 2>&1"
            + (a.cmd ? " || command -v " + a.cmd + " >/dev/null" : "") + "; } && echo " + a.id).join("; ")]
        stdout: StdioCollector { onStreamFinished: { const h = {}; text.split("\n").filter(Boolean).forEach(i => h[i] = true); page.appsHave = h } }
    }
    Process { id: hwCheck; command: ["python3", "-I", page.dir + "hwcheck.py"]
        stdout: StdioCollector { onStreamFinished: { try { page.hw = JSON.parse(text) } catch (e) {} } } }
    Process { id: fingerStatus; command: ["bash", page.dir + "fingerprint.sh", "status"]
        stdout: StdioCollector { onStreamFinished: { try { page.finger = JSON.parse(text) } catch (e) {} } } }

    // ── Mode ──
    SettingGroup {
        title: "Mode"
        ChoiceRow {
            icon: Modes.dev ? "code" : "auto_awesome"
            title: Modes.dev ? "Developer mode is on" : "Normal mode"
            sub: Modes.dev ? "Lighter on the GPU and CPU, so your IDE, emulator and browser run smoother and the laptop stays cooler. Normal puts everything back the way you had it."
                           : "Everything on. Developer mode turns off what costs power just for looks, and Normal brings it all back."
            current: Config.o.mode
            options: [{ label: "Normal", value: "normal", icon: "auto_awesome" }, { label: "Developer", value: "developer", icon: "code" }]
            onChosen: v => Modes.set(v)
        }
        Repeater {
            model: Modes.summary
            Row {
                required property var modelData
                x: 56; spacing: 10
                MaterialIcon { text: modelData.icon; size: 16; color: Modes.dev ? Theme.tertiary : Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
                StyledText { text: modelData.text; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    // ── NullRoot ──
    SettingGroup {
        title: "NullRoot updates"
        SettingRow {
            icon: "system_update_alt"
            title: nrCheck.running ? "Checking…"
                 : page.nr.error ? "Can't update by itself"
                 : page.nr.behind > 0 ? "NullRoot " + page.nr.latest + " is ready (" + page.nr.behind + " change" + (page.nr.behind > 1 ? "s" : "") + ")"
                 : "NullRoot " + (page.nr.version ?? "") + " is up to date"
            sub: page.nrMsg ? page.nrMsg
               : page.nr.error ? "This copy isn't a git checkout. Clone it from GitHub to get updates here."
               : page.nr.behind > 0 ? "Updates, runs any config fixes the new version needs, then restarts the shell. If the new one doesn't start, the old one keeps running."
                   + (page.nr.dirty ? " Your own edits are put aside and put back after." : "")
               : "Checked just now."
            Row {
                spacing: 8
                WavyCircle { visible: nrCheck.running || nrApply.running; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; indeterminate: true; thickness: 3; amplitude: 0.8 }
                Chip { visible: !nrApply.running; icon: "refresh"; text: "Check"; onClicked: { page.nrMsg = ""; nrCheck.running = true } }
                Chip { visible: !nrApply.running; icon: "restart_alt"; text: "Reload shell"; onClicked: Ui.reloadShell() }
                Chip { visible: (page.nr.behind ?? 0) > 0 && !nrApply.running; icon: "download"; text: "Update"; filled: true; onClicked: nrApply.running = true }
            }
        }
        Repeater {
            model: (page.nr.changes ?? []).slice(0, 6)
            StyledText {
                required property string modelData
                x: 56; width: parent.width - 72
                text: "•  " + modelData
                elide: Text.ElideRight
                font.pixelSize: 12; color: Theme.colOnSurfaceVariant
            }
        }
    }

    // ── Arch ──
    SettingGroup {
        title: "System updates"
        SettingRow {
            icon: "deployed_code_update"
            title: Updates.checking ? "Checking…" : Updates.count > 0 ? Updates.count + " updates" + (Updates.aurCount ? " (" + Updates.aurCount + " from the AUR)" : "") : "Your system is up to date"
            sub: page.snap.ready ? "A snapshot is taken before it starts." : "Tip: set up snapshots below, so a bad update can be undone from the boot menu."
            Row {
                spacing: 8
                Chip { icon: "refresh"; text: "Check"; onClicked: Updates.check() }
                Chip { visible: Updates.count > 0; icon: "download"; text: "Update"; filled: true; onClicked: Updates.update() }
            }
        }
        SettingRow {
            icon: "package_2"
            title: Updates.helper ? "AUR helper: " + Object.keys(Updates.helperFound).join(" and ") : "No AUR helper yet"
            sub: Updates.helper ? "Apps and updates from the AUR go through " + Updates.helper + "."
                                : "Install paru or yay to get apps from the AUR and keep them updated. Opens a terminal for your password."
            Row {
                spacing: 8
                Repeater {
                    model: [{ id: "paru", name: "Paru" }, { id: "yay", name: "Yay" }]
                    Chip {
                        required property var modelData
                        readonly property bool have: Updates.helperFound[modelData.id] === true
                        icon: have ? "check_circle" : "download"
                        text: modelData.name
                        filled: have
                        onClicked: if (!have) page.inTerminal("bash '" + page.dir + "aurhelper.sh' install " + modelData.id, "installing " + modelData.id)
                    }
                }
            }
        }
        SettingRow {
            icon: "apps"
            title: "Install or remove apps"
            sub: "Search the Arch repos and the AUR (Super + Shift + I)."
            clickable: true
            onClicked: { Ui.settingsOpen = false; Ui.open("packages") }
            MaterialIcon { text: "chevron_right"; color: Theme.colOnSurfaceVariant }
        }
    }

    // ── Popular apps ──
    SettingGroup {
        title: "Popular apps"
        SettingRow {
            icon: "download"
            title: "Browsers and code editors"
            sub: Updates.helper ? "One click installs it from the AUR with " + Updates.helper + " in a terminal. Green ones are already here."
                                : "These come from the AUR: install paru or yay above first."
            wide: true
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: page.apps
                    Chip {
                        required property var modelData
                        readonly property bool have: page.appsHave[modelData.id] === true
                        icon: have ? "check_circle" : modelData.icon
                        text: modelData.name
                        filled: have
                        enabled: have || Updates.helper !== ""
                        opacity: enabled ? 1 : 0.5
                        onClicked: if (!have) page.inTerminal(Updates.helper + " -S --needed " + modelData.id, "installing " + modelData.name)
                    }
                }
            }
        }
    }

    // ── Snapshots ──
    SettingGroup {
        title: "Snapshots"
        SettingRow {
            icon: "history"
            title: page.snap.ready ? "Snapshots are on" : page.snap.btrfs === false ? "Not available" : "Go back in time after a bad update"
            sub: page.snap.ready
                ? "Every install and update saves the system first." + (page.snap.sync ? " To go back: reboot and pick a snapshot in the Limine menu." : " Add limine-snapper-sync to boot them from Limine.")
                : page.snap.btrfs === false ? "Your system drive isn't btrfs, which snapshots need."
                : "One-time setup: installs snapper and snap-pac" + (page.snap.limine ? ", and puts snapshots in your Limine boot menu" : "") + ". Asks for your password in a terminal."
            Row {
                spacing: 8
                Chip {
                    visible: !page.snap.ready && page.snap.btrfs === true
                    icon: "settings_backup_restore"; text: "Set up"; filled: true
                    onClicked: page.inTerminal("bash '" + page.dir + "snapshots.sh' setup", "snapshots")
                }
                Chip {
                    visible: !!page.snap.ready
                    icon: "add"; text: "Take one now"
                    onClicked: { snapDo.command = ["bash", page.dir + "snapshots.sh", "create", "Made in NullRoot Settings"]; snapDo.running = true }
                }
            }
        }
        Repeater {
            model: page.snaps
            Rectangle {
                id: srow
                required property var modelData
                width: parent.width; height: 48
                radius: Theme.r(16)
                color: sh.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                MouseArea { id: sh; anchors.fill: parent; hoverEnabled: true }
                StyledText {
                    x: 56; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 120
                    elide: Text.ElideRight
                    text: "#" + srow.modelData.number + "  ·  " + (srow.modelData.description || srow.modelData.type) + "  ·  " + (srow.modelData.date ?? "")
                    font.pixelSize: 13
                }
                IconButton {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    size: 34; icon: "delete"
                    onClicked: { snapDo.command = ["bash", page.dir + "snapshots.sh", "delete", String(srow.modelData.number)]; snapDo.running = true }
                }
            }
        }
    }

    // ── Hardware ──
    SettingGroup {
        title: "Hardware check"
        SettingRow {
            icon: "memory"
            readonly property int bad: page.hw.filter(c => c.ok === false).length
            title: hwCheck.running ? "Checking…" : bad ? bad + " thing" + (bad > 1 ? "s" : "") + " to look at" : "Everything looks right"
            sub: "Drivers, memory, drive, battery, temperature, Wi-Fi, sound and firmware."
            Chip { icon: "refresh"; text: "Check again"; onClicked: hwCheck.running = true }
        }
        Repeater {
            model: page.hw
            Item {
                required property var modelData
                width: parent.width; height: 50
                MaterialIcon {
                    x: 16; anchors.verticalCenter: parent.verticalCenter
                    text: modelData.ok === true ? "check_circle" : modelData.ok === false ? "error" : "info"
                    fill: 1
                    color: modelData.ok === true ? Theme.primary : modelData.ok === false ? Theme.errorColor : Theme.colOnSurfaceVariant
                }
                Column {
                    x: 56; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 56 - (fixChip.visible ? fixChip.width + 24 : 16)
                    StyledText { width: parent.width; text: modelData.title; elide: Text.ElideRight; font.pixelSize: 13; font.weight: Font.DemiBold }
                    StyledText { width: parent.width; text: modelData.detail; elide: Text.ElideRight; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                }
                Chip {
                    id: fixChip
                    visible: modelData.fix !== ""
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    size: 32; icon: "build"; text: "Fix"
                    onClicked: page.inTerminal(modelData.fix, modelData.title)
                }
            }
        }
    }

    // ── Developer tools ──
    SettingGroup {
        title: "Developer tools"
        SettingRow {
            icon: "code"
            title: "Languages, Docker and databases"
            sub: "One click installs and sets it up in a terminal. Green ones are already here."
            wide: true
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: [
                        { id: "node", name: "Node.js", icon: "javascript" }, { id: "pnpm", name: "pnpm", icon: "inventory_2" },
                        { id: "python", name: "Python + uv", icon: "terminal" }, { id: "rust", name: "Rust", icon: "settings" },
                        { id: "go", name: "Go", icon: "speed" }, { id: "java", name: "Java", icon: "coffee" },
                        { id: "ruby", name: "Ruby", icon: "diamond" }, { id: "php", name: "PHP", icon: "php" },
                        { id: "docker", name: "Docker", icon: "deployed_code" }, { id: "postgres", name: "PostgreSQL", icon: "database" },
                        { id: "mariadb", name: "MariaDB", icon: "database" }, { id: "valkey", name: "Valkey (Redis)", icon: "memory" }
                    ]
                    Chip {
                        required property var modelData
                        readonly property bool have: page.dev[modelData.id] === true
                        icon: have ? "check_circle" : modelData.icon
                        text: modelData.name
                        filled: have
                        onClicked: if (!have) { devCmd.label = modelData.name; devCmd.command = ["bash", page.dir + "devtools.sh", "cmd", modelData.id]; devCmd.running = true }
                    }
                }
            }
        }
    }

    // ── Fingerprint ──
    SettingGroup {
        title: "Fingerprint"
        SettingRow {
            icon: "fingerprint"
            title: page.finger.reader === false ? "No fingerprint reader found"
                 : page.finger.sudo ? "Fingerprint is on" : "Use your finger instead of typing your password"
            sub: page.finger.reader === false ? "This computer doesn't seem to have a reader NullRoot knows."
               : page.finger.sudo ? "sudo and password prompts take your finger." : "Installs fprintd, saves a finger and adds it to sudo and password prompts."
            Row {
                spacing: 8
                Chip {
                    visible: page.finger.reader === true && !page.finger.sudo
                    icon: "fingerprint"; text: "Set up"; filled: true
                    onClicked: page.inTerminal("bash '" + page.dir + "fingerprint.sh' setup", "fingerprint")
                }
                Chip {
                    visible: !!page.finger.sudo
                    icon: "block"; text: "Turn off"
                    onClicked: page.inTerminal("bash '" + page.dir + "fingerprint.sh' remove", "fingerprint")
                }
            }
        }
    }
}
