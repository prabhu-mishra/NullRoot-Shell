import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../../launcher"
import "../parts"

Page {
    id: page
    title: "Default apps"
    sub: "Which app opens your links, files, music and videos."

    // find: Default browser | links web firefox chrome
    // find: Default file manager | folders dolphin
    // find: Default terminal | kitty
    // find: Default video and music player | movies songs
    // find: Default picture viewer | images photos
    // find: Default editor and AI agent | code documents
    Component.onCompleted: DefaultApps.scan()

    readonly property var keys: ({ terminal: "Super + W", files: "Super + E", browser: "Super + B", editor: "Super + N", ai: "Super + G" })

    StyledText {
        visible: !DefaultApps.loaded
        text: "Looking at your apps…"
        color: Theme.colOnSurfaceVariant
    }

    SettingGroup {
        visible: DefaultApps.loaded
        Repeater {
            model: DefaultApps.categories
            SettingRow {
                id: row
                required property var modelData
                readonly property var c: modelData
                icon: c.icon
                title: c.name + (page.keys[c.id] ? "   ·   " + page.keys[c.id] : "")
                sub: c.current ? "Now: " + c.currentName : (c.apps.length ? "Not chosen yet" : "Nothing installed for this yet")
                wide: true

                Column {
                    width: parent.width
                    spacing: 8

                    Flow {
                        width: parent.width
                        spacing: 6
                        // installed apps that can do it
                        Repeater {
                            model: row.c.apps
                            Rectangle {
                                id: chip
                                required property var modelData
                                readonly property bool on: row.c.current === modelData.id
                                height: 36
                                width: chipRow.implicitWidth + 24
                                radius: on ? Theme.r(12) : 18
                                color: on ? Theme.secondaryContainer : "transparent"
                                border.width: on ? 0 : 1
                                border.color: Theme.outlineVariant
                                Behavior on radius { NumberAnimation { duration: Theme.dur(250) } }
                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Loader {
                                        anchors.verticalCenter: parent.verticalCenter
                                        sourceComponent: chip.modelData.icon ? appIcon : symbol
                                        Component { id: appIcon; AppIcon { size: 20; entry: chip.modelData } }
                                        Component { id: symbol; MaterialIcon { text: chip.on ? "check" : row.c.icon; size: 18; color: chip.on ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant } }
                                    }
                                    StyledText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: chip.modelData.name
                                        font.pixelSize: 13
                                        color: chip.on ? Theme.colOnSecondaryContainer : Theme.colOnSurface
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (!chip.on) DefaultApps.set(row.c.id, chip.modelData.id)
                                }
                            }
                        }
                        // try it
                        Chip {
                            visible: !!row.c.role && !!row.c.current
                            size: 36
                            icon: "open_in_new"
                            text: "Try"
                            onClicked: DefaultApps.open(row.c.role)
                        }
                    }

                    // AI agent: any command you like
                    Row {
                        visible: row.c.id === "ai"
                        width: parent.width
                        spacing: 8
                        TextBox {
                            id: aiCmd
                            width: parent.width - aiSet.width - 8
                            placeholderText: "Other command, e.g. opencode, codex, ollama run llama3"
                            onAccepted: aiSet.clicked()
                        }
                        Chip {
                            id: aiSet
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "check"; text: "Use"; filled: true
                            onClicked: if (aiCmd.text.trim()) { DefaultApps.set("ai", aiCmd.text.trim()); aiCmd.text = "" }
                        }
                    }

                    // suggestions to install
                    Flow {
                        visible: row.c.suggest.length > 0 && row.c.id !== "ai"
                        width: parent.width
                        spacing: 6
                        StyledText {
                            height: 30
                            verticalAlignment: Text.AlignVCenter
                            text: row.c.apps.length ? "More:" : "Get one:"
                            font.pixelSize: 12
                            color: Theme.colOnSurfaceVariant
                        }
                        Repeater {
                            model: row.c.suggest          // already without what's installed (scripts/defaults.py)
                            Chip {
                                required property var modelData
                                // AUR apps need paru or yay (Settings → System → AUR helper)
                                readonly property bool can: !modelData.aur || Updates.helper !== ""
                                size: 30
                                icon: can ? "download" : "block"
                                text: modelData.name
                                enabled: can
                                opacity: can ? 1 : 0.5
                                onClicked: DefaultApps.install(modelData.pkg, modelData.aur)
                            }
                        }
                        StyledText {
                            visible: row.c.suggest.some(s => s.aur) && Updates.helper === ""
                            height: 30
                            verticalAlignment: Text.AlignVCenter
                            text: "Greyed out ones come from the AUR: install paru or yay in Settings → System."
                            font.pixelSize: 11
                            color: Theme.colOnSurfaceVariant
                        }
                    }
                }
            }
        }
    }

    Row {
        spacing: 8
        Chip { icon: "refresh"; text: "Check again"; onClicked: DefaultApps.scan() }
    }

    // ── Dolphin, set up properly (scripts/dolphin-setup.sh) ──
    readonly property bool dolphin: (DefaultApps.categories.find(c => c.id === "files")?.current ?? "") === "org.kde.dolphin.desktop"
    property string dolphinMsg: ""
    property string dolphinMissing: ""
    Process { id: dolphinCheck; running: page.dolphin; command: ["bash", Quickshell.shellDir + "/scripts/dolphin-setup.sh", "missing"]
        stdout: StdioCollector { onStreamFinished: page.dolphinMissing = text.trim().split("\n").filter(x => x).join(" ") } }
    Process { id: dolphinSetup; command: ["bash", Quickshell.shellDir + "/scripts/dolphin-setup.sh"]
        stdout: StdioCollector { onStreamFinished: page.dolphinMsg = "Done. Close and reopen Dolphin to see it." } }
    SettingGroup {
        visible: page.dolphin
        title: "Dolphin"
        SettingRow {
            icon: "folder_special"
            title: "Set up Dolphin"
            sub: page.dolphinMsg || "Tabs that come back, previews for pictures, videos and PDFs, one tidy view for every folder, and right-click actions: open a terminal or your code editor here, set as wallpaper, copy the path. Safe to run again."
            Chip { icon: "auto_fix_high"; text: dolphinSetup.running ? "Setting up…" : "Set up"; filled: true; onClicked: { page.dolphinMsg = ""; dolphinSetup.running = true } }
        }
        SettingRow {
            visible: page.dolphinMissing !== ""
            icon: "extension"
            title: "More for Dolphin"
            sub: "Video and PDF previews, Extract / Compress, the terminal panel (F4) and Open as administrator. Installs: " + page.dolphinMissing
            Chip {
                icon: "download"; text: "Install"
                onClicked: {
                    Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal", "-e", "sh", "-c",
                        "echo 'NullRoot: extras for Dolphin'; echo; sudo pacman -S --needed " + page.dolphinMissing + "; echo; read -p 'Press Enter to close' _"])
                    recheckDolphin.start()
                }
            }
        }
    }
    Timer { id: recheckDolphin; interval: 8000; repeat: true; property int n: 0
        onTriggered: { dolphinCheck.running = true; if (++n > 20) { n = 0; stop() } } }

    SettingGroup {
        title: "Keys and the command line"
        hint: "For the terminal and your own scripts"
        advanced: true
        SettingRow {
            icon: "keyboard"
            title: "Keys that open them"
            sub: "Super + W terminal · Super + E files · Super + B browser · Super + N code editor · Super + G AI agent"
        }
        SettingRow {
            icon: "terminal"
            title: "nr-open"
            sub: Quickshell.shellDir.replace(Quickshell.env("HOME"), "~") + "/scripts/nr-open terminal | browser | files | editor | ai | video | music | images | pdf | mail\nUse it in your own keybinds or scripts; it always starts what you picked here."
        }
    }
}
