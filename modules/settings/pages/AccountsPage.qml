import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Settings → Accounts: Google Drives, Claude profiles, GitHub accounts and the
// git name and email each folder commits with (services/Accounts.qml).
Page {
    id: page
    title: "Accounts"
    sub: "Log in once and stay logged in."

    Component.onCompleted: {
        Accounts.watching = true
        Accounts.refresh()
        aboutTimer.start()
    }
    Component.onDestruction: Accounts.watching = false
    // space used: once the list is in
    Timer { id: aboutTimer; interval: 1500; onTriggered: { for (const d of Accounts.drives) if (d.mounted) Accounts.askAbout(d.name) } }

    function gb(b) { return b >= 1e12 ? (b / 1e12).toFixed(1) + " TB" : (b / 1e9).toFixed(b >= 1e10 ? 0 : 1) + " GB" }
    function ago(t) {
        if (!t) return "not yet"
        const m = Math.round((Date.now() / 1000 - t) / 60)
        return m < 1 ? "just now" : m < 60 ? m + " min ago" : m < 1440 ? Math.round(m / 60) + " h ago" : Math.round(m / 1440) + " days ago"
    }

    // what just happened
    Rectangle {
        visible: Accounts.msg !== ""
        width: parent.width; height: msgText.implicitHeight + 22
        radius: Theme.r(18)
        color: Accounts.msgOk ? Theme.secondaryContainer : Theme.errorContainer
        StyledText {
            id: msgText
            x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
            text: Accounts.msg; wrapMode: Text.Wrap; font.pixelSize: 13
            color: Accounts.msgOk ? Theme.colOnSecondaryContainer : Theme.colOnErrorContainer
        }
    }

    // ── Google Drive ──
    SettingGroup {
        title: "Google Drive"
        SettingRow {
            visible: Accounts.loaded && !Accounts.rclone
            icon: "cloud_off"
            title: "rclone isn't installed"
            sub: "NullRoot uses it to put your Drives in your files"
            Chip { icon: "download"; text: "Install"; filled: true; onClicked: Accounts.installRclone() }
        }
        Repeater {
            model: Accounts.drives
            SettingRow {
                id: dr
                required property var modelData
                readonly property var d: modelData
                readonly property var space: Accounts.about[d.name]
                icon: d.mounted ? "cloud_done" : d.on ? "cloud_sync" : "cloud_off"
                title: d.name
                sub: (d.mounted ? "~/Drives/" + d.name : d.on ? "Connecting…" : "Not connected")
                     + (dr.space && dr.space.total ? "  ·  " + page.gb(dr.space.used) + " of " + page.gb(dr.space.total) + " used" : "")
                wide: true
                Column {
                    width: parent.width
                    spacing: 8
                    Rectangle {
                        visible: !!(dr.space && dr.space.total)
                        width: parent.width; height: 6; radius: 3
                        color: Theme.surfaceContainerHighest
                        Rectangle {
                            width: parent.width * Math.min(1, dr.space ? dr.space.used / Math.max(1, dr.space.total) : 0)
                            height: parent.height; radius: 3
                            color: dr.space && dr.space.used / Math.max(1, dr.space.total) > 0.9 ? Theme.errorColor : Theme.primary
                        }
                    }
                    Flow {
                        width: parent.width
                        spacing: 6
                        Chip { size: 30; icon: "folder_open"; text: "Open"; visible: dr.d.mounted; onClicked: { Ui.settingsOpen = false; Accounts.openDrive(dr.d.name) } }
                        Chip { size: 30; icon: dr.d.on ? "link_off" : "link"; text: dr.d.on ? "Disconnect" : "Connect"; onClicked: Accounts.driveOn(dr.d.name, !dr.d.on) }
                        Chip { size: 30; icon: "backup"; text: "Back up a folder"; onClicked: Accounts.addBackup(dr.d.name) }
                        Chip {
                            id: rm
                            property bool sure: false
                            size: 30; icon: "delete"; text: sure ? "Sure? Tap again" : "Remove"
                            filled: sure
                            onClicked: { if (sure) Accounts.removeDrive(dr.d.name); else { sure = true; rmTimer.restart() } }
                            Timer { id: rmTimer; interval: 3000; onTriggered: rm.sure = false }
                        }
                    }
                    // folders copied up to it
                    Repeater {
                        model: dr.d.backups
                        Row {
                            required property string modelData
                            spacing: 8
                            MaterialIcon { text: "folder"; size: 18; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.replace(Quickshell.env("HOME"), "~") + "  →  NullRoot backups/" + modelData.split("/").pop()
                                font.pixelSize: 12
                            }
                            IconButton { size: 26; icon: "close"; onClicked: Accounts.removeBackup(dr.d.name, modelData) }
                        }
                    }
                    StyledText {
                        visible: dr.d.backups.length > 0
                        text: "Copied up every 30 minutes (new and changed files; nothing is deleted on Drive). Last: " + page.ago(dr.d.lastBackup)
                              + (dr.d.backupError ? "  ·  " + dr.d.backupError : "")
                        width: parent.width; wrapMode: Text.Wrap
                        font.pixelSize: 11; color: dr.d.backupError ? Theme.errorColor : Theme.colOnSurfaceVariant
                    }
                }
            }
        }
        SettingRow {
            visible: !!Accounts.rclone
            icon: "add_to_drive"
            title: "Add a Google Drive"
            sub: "A name for it (like Personal or College), then log in to that Google account in your browser. It shows up at ~/Drives/<name> and in Dolphin."
            wide: true
            Row {
                width: parent.width
                spacing: 8
                TextBox { id: driveName; width: parent.width - addDrive.width - 8; placeholderText: "Personal"; onAccepted: addDrive.clicked() }
                Chip { id: addDrive; anchors.verticalCenter: parent.verticalCenter; icon: "add"; text: "Log in"; filled: true
                       onClicked: { Accounts.addDrive(driveName.text.trim() || "Personal"); driveName.text = "" } }
            }
        }
        SwitchRow {
            visible: Accounts.drives.length > 0
            key: "drivesLockOff"
            icon: "lock"
            title: "Disconnect while locked"
            sub: "Drives go away when the screen locks and come back when you unlock"
        }
        SettingRow {
            visible: Accounts.drives.some(d => d.backups.length > 0)
            icon: "cloud_upload"
            title: "Back up now"
            sub: "Don't wait for the next 30 minutes"
            Chip { icon: "cloud_upload"; text: "Back up"; onClicked: Accounts.backupNow() }
        }
    }

    // ── Claude ──
    SettingGroup {
        title: "Claude Code"
        SettingRow {
            visible: !Accounts.claude.installed
            icon: "terminal"
            title: "Claude Code isn't installed"
            sub: "claude.com/claude-code"
        }
        Repeater {
            model: Accounts.claude.installed ? Accounts.claude.profiles : []
            SettingRow {
                id: cp
                required property var modelData
                icon: modelData.main ? "person" : "badge"
                title: "Claude (" + modelData.name + ")"
                sub: (modelData.loggedIn ? "Logged in" : "Not logged in yet: open it and type /login")
                     + (modelData.main ? "  ·  your usual one" : "")
                Row {
                    spacing: 6
                    Chip { size: 30; icon: "open_in_new"; text: "Open"; filled: true; onClicked: { Ui.settingsOpen = false; Accounts.openClaude(cp.modelData.id) } }
                    IconButton { size: 30; icon: "delete"; visible: !cp.modelData.main; onClicked: Accounts.removeClaude(cp.modelData.id) }
                }
            }
        }
        SettingRow {
            visible: Accounts.claude.installed
            icon: "person_add"
            title: "Another account"
            sub: "Its own login, history and settings. It's in the app launcher too, as Claude (name)."
            wide: true
            Row {
                width: parent.width
                spacing: 8
                TextBox { id: claudeName; width: parent.width - addClaude.width - 8; placeholderText: "Work"; onAccepted: addClaude.clicked() }
                Chip { id: addClaude; anchors.verticalCenter: parent.verticalCenter; icon: "add"; text: "Add"; filled: true
                       onClicked: if (claudeName.text.trim()) { Accounts.addClaude(claudeName.text.trim()); claudeName.text = "" } }
            }
        }
    }

    // ── Claude: tell me when it's done or needs me ──
    SettingGroup {
        title: "Claude Code in the notch"
        visible: Accounts.claude.installed
        SettingRow {
            icon: ClaudeWatch.upToDate ? "notifications_active" : "notification_add"
            find: "Claude in the notch | hooks connect ai"
            title: ClaudeWatch.upToDate ? "Claude talks to NullRoot" : ClaudeWatch.hooked ? "Update the lines" : "Set it up once"
            sub: ClaudeWatch.upToDate
                 ? "When Claude asks for permission, the notch opens with Allow, Always, Deny, Deny & stop or In terminal. Open the notch → Claude tab for Bit and your sessions. (With a bar instead of the notch or island, Claude asks in the terminal and you get a notification.)"
                 : ClaudeWatch.hooked
                 ? "You have older lines. The new ones let you answer Claude's permission requests from the notch, and let Bit show what Claude is doing: thinking, running a command, editing, on the web."
                 : "Copy the lines below into ~/.claude/settings.json (and each extra account's settings.json). If that file already has \"hooks\", put these inside it. Then restart Claude."
            wide: true
            Column {
                width: parent.width
                spacing: 8
                Rectangle {
                    visible: !ClaudeWatch.upToDate
                    width: parent.width; height: Math.min(snip.implicitHeight, 220) + 20
                    clip: true
                    radius: Theme.r(14)
                    color: Theme.surfaceContainerHighest
                    StyledText {
                        id: snip
                        x: 12; y: 10; width: parent.width - 24
                        text: ClaudeWatch.snippet
                        font.family: "monospace"; font.pixelSize: 11
                        wrapMode: Text.WrapAnywhere
                        color: Theme.colOnSurfaceVariant
                    }
                }
                Flow {
                    width: parent.width
                    spacing: 6
                    Chip { icon: "content_copy"; text: copied.running ? "Copied" : "Copy the lines"; filled: !ClaudeWatch.upToDate; onClicked: { ClaudeWatch.copySnippet(); copied.restart() }
                           Timer { id: copied; interval: 2000 } }
                    Chip { icon: "refresh"; text: "Check again"; visible: !ClaudeWatch.upToDate; onClicked: ClaudeWatch.check() }
                    Chip { icon: "science"; text: "Try it"; onClicked: { Ui.settingsOpen = false; ClaudeWatch.test() } }
                }
            }
        }
        SliderRow {
            key: "claudeAskWait"; icon: "hourglass_top"; title: "Wait for my answer"
            from: 10; to: 590; stepSize: 10
            format: v => Math.round(v) < 60 ? Math.round(v) + " s" : Math.floor(v / 60) + " min" + (Math.round(v) % 60 ? " " + Math.round(v) % 60 + " s" : "")
        }
        SwitchRow { key: "claudeNotifyDone"; icon: "task_alt"; title: "When it finishes"; sub: "Its answer is ready" }
        SwitchRow { key: "claudeNotifyAsk"; icon: "front_hand"; title: "When it needs you"; sub: "A permission to give, or it's waiting for you" }
        SwitchRow { key: "claudeQuietFocused"; icon: "visibility_off"; title: "Not while I'm looking at it"; sub: "Quiet when its terminal is the window you're on" }
        Repeater {
            model: ClaudeWatch.recent.slice(0, 3)
            SettingRow {
                required property var modelData
                icon: modelData.kind === "done" ? "task_alt" : "front_hand"
                title: modelData.project + " · " + modelData.message
                sub: Qt.formatTime(new Date(modelData.time), "hh:mm")
            }
        }
    }

    // ── GitHub ──
    SettingGroup {
        title: "GitHub"
        SettingRow {
            visible: Accounts.loaded && !Accounts.github.installed
            icon: "commit"
            title: "GitHub CLI isn't installed"
            sub: "sudo pacman -S github-cli"
        }
        Repeater {
            model: Accounts.github.accounts
            SettingRow {
                id: gh
                required property var modelData
                icon: modelData.active ? "check_circle" : "account_circle"
                title: modelData.user
                sub: (modelData.active ? "In use: pushes and gh go through this one" : "Logged in") + (modelData.ok ? "" : "  ·  needs logging in again")
                Row {
                    spacing: 6
                    Chip { size: 30; icon: "swap_horiz"; text: "Use this"; visible: !gh.modelData.active; filled: true; onClicked: Accounts.ghSwitch(gh.modelData.user) }
                    Chip {
                        id: out
                        property bool sure: false
                        size: 30; icon: "logout"; text: sure ? "Sure? Tap again" : "Log out"; filled: sure
                        onClicked: { if (sure) Accounts.ghRemove(gh.modelData.user); else { sure = true; outTimer.restart() } }
                        Timer { id: outTimer; interval: 3000; onTriggered: out.sure = false }
                    }
                }
            }
        }
        SettingRow {
            visible: Accounts.github.installed
            icon: "person_add"
            title: "Add a GitHub account"
            sub: "Logs in through your browser"
            Chip { icon: "add"; text: "Log in"; onClicked: Accounts.ghAdd() }
        }
    }

    // ── git identity ──
    SettingGroup {
        title: "Git: who you commit as"
        hint: "For developers"
        advanced: true
        SettingRow {
            icon: "person"
            title: "Everywhere"
            sub: "Unless a folder below says otherwise"
            wide: true
            Row {
                width: parent.width
                spacing: 8
                TextBox { id: gName; width: (parent.width - saveG.width - 16) * 0.45; text: Accounts.git.name; placeholderText: "Name" }
                TextBox { id: gEmail; width: (parent.width - saveG.width - 16) * 0.55; text: Accounts.git.email; placeholderText: "Email" }
                Chip { id: saveG; anchors.verticalCenter: parent.verticalCenter; icon: "check"; text: "Save"
                       enabled: gName.text !== Accounts.git.name || gEmail.text !== Accounts.git.email
                       opacity: enabled ? 1 : 0.4
                       onClicked: Accounts.setGitGlobal(gName.text, gEmail.text) }
            }
        }
        Repeater {
            model: Accounts.git.rules
            SettingRow {
                id: rule
                required property var modelData
                icon: "folder_special"
                title: modelData.folder
                sub: "Commits as " + modelData.name + " <" + modelData.email + ">"
                IconButton { size: 30; icon: "delete"; onClicked: Accounts.removeGitRule(rule.modelData.folder) }
            }
        }
        SettingRow {
            icon: "create_new_folder"
            title: "A different one for a folder"
            sub: "Every repo inside it, like ~/work, commits with this name and email"
            wide: true
            Column {
                width: parent.width
                spacing: 8
                TextBox { id: rFolder; width: parent.width; placeholderText: "~/work" }
                Row {
                    width: parent.width
                    spacing: 8
                    TextBox { id: rName; width: (parent.width - addRule.width - 16) * 0.45; placeholderText: "Name" }
                    TextBox { id: rEmail; width: (parent.width - addRule.width - 16) * 0.55; placeholderText: "Email" }
                    Chip { id: addRule; anchors.verticalCenter: parent.verticalCenter; icon: "add"; text: "Add"; filled: true
                           onClicked: if (rFolder.text && rName.text && rEmail.text) { Accounts.addGitRule(rFolder.text, rName.text, rEmail.text); rFolder.text = ""; rName.text = ""; rEmail.text = "" } }
                }
            }
        }
    }
}
