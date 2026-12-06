import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Plugin manager: your own plugins in ~/.config/nullroot/plugins.
Page {
    id: page
    title: "Plugins"
    sub: "Your own add-ons for the bar, desktop, control centre and launcher. Nothing is preinstalled; only plugins you add and switch on are loaded."

    Component.onCompleted: { Plugins.scan(); if (Plugins.focusId) { expanded = Plugins.focusId; Plugins.focusId = "" } }
    Connections {
        target: Plugins
        function onFocusIdChanged() { if (Plugins.focusId) { page.expanded = Plugins.focusId; Plugins.focusId = "" } }
    }

    readonly property var partNames: ({
        bar: ["Bar", "toolbar"], desktop: ["Desktop", "widgets"], controlCenter: ["Control centre", "tune"],
        launcher: ["Launcher", "search"], daemon: ["Background", "memory"], settings: ["Settings", "settings"]
    })
    property string mode: ""            // "" | "new" | "install"
    property string expanded: ""        // plugin whose settings are open
    property string confirmRemove: ""

    // ── actions ──
    Flow {
        width: parent.width
        spacing: 8
        Chip { icon: "add"; text: "New plugin"; filled: page.mode !== "new"; selected: page.mode === "new"; onClicked: page.mode = page.mode === "new" ? "" : "new" }
        Chip { icon: "download"; text: "Install from Git"; selected: page.mode === "install"; onClicked: page.mode = page.mode === "install" ? "" : "install" }
        Chip { icon: "folder_open"; text: "Open folder"; onClicked: Plugins.openFolder("") }
        Chip { icon: "refresh"; text: "Reload shell"; onClicked: Plugins.reload() }
    }

    // ── new plugin ──
    SettingGroup {
        visible: page.mode === "new"
        title: "New plugin"
        SettingRow {
            id: newRow
            icon: "extension"
            title: "Name and parts"
            sub: "Makes a working starter in ~/.config/nullroot/plugins/<name>, ready to edit."
            wide: true
            property var parts: ["bar"]
            Column {
                width: parent.width
                spacing: 10
                TextBox { id: newName; width: parent.width; placeholderText: "e.g. Weather, Pomodoro, Crypto price"; onAccepted: create.clicked() }
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: [["bar", "bar"], ["desktop", "desktop"], ["cc", "controlCenter"], ["launcher", "launcher"], ["daemon", "daemon"], ["settings", "settings"]]
                        Chip {
                            required property var modelData
                            size: 32
                            icon: page.partNames[modelData[1]][1]
                            text: page.partNames[modelData[1]][0]
                            selected: newRow.parts.indexOf(modelData[0]) !== -1
                            onClicked: newRow.parts = selected ? newRow.parts.filter(p => p !== modelData[0]) : newRow.parts.concat([modelData[0]])
                        }
                    }
                }
                Chip {
                    id: create
                    icon: "check"; text: Plugins.busy ? "Working…" : "Create"; filled: true
                    onClicked: {
                        if (!newName.text.trim() || !newRow.parts.length || Plugins.busy) return
                        Plugins.create(newName.text.trim(), newRow.parts)
                        newName.text = ""
                        page.mode = ""
                    }
                }
            }
        }
    }

    // ── install ──
    SettingGroup {
        visible: page.mode === "install"
        title: "Install from Git"
        SettingRow {
            icon: "download"
            title: "Repository URL"
            sub: "Plugins run with your full user rights. Only install ones you trust or wrote yourself."
            wide: true
            Row {
                width: parent.width
                spacing: 8
                TextBox { id: url; width: parent.width - installBtn.width - 8; placeholderText: "https://github.com/you/nullroot-plugin-name"; onAccepted: installBtn.clicked() }
                Chip {
                    id: installBtn
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "download"; text: Plugins.busy ? "Working…" : "Install"; filled: true
                    onClicked: { if (url.text.trim() && !Plugins.busy) { Plugins.install(url.text.trim()); url.text = ""; page.mode = "" } }
                }
            }
        }
    }

    // ── result of the last action ──
    Rectangle {
        visible: Plugins.message !== ""
        width: parent.width
        height: msg.implicitHeight + 24
        radius: Theme.r(16)
        color: Plugins.messageIsError ? Theme.errorContainer : Theme.secondaryContainer
        Row {
            id: msg
            x: 16; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 32
            spacing: 10
            MaterialIcon {
                text: Plugins.messageIsError ? "error" : "check_circle"
                color: Plugins.messageIsError ? Theme.colOnErrorContainer : Theme.colOnSecondaryContainer
            }
            StyledText {
                width: parent.width - 40
                anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.Wrap
                text: Plugins.message + (Plugins.messageIsError ? "" : ". Switch it on below.")
                color: Plugins.messageIsError ? Theme.colOnErrorContainer : Theme.colOnSecondaryContainer
            }
        }
    }

    // ── empty state ──
    Column {
        visible: Plugins.scanned && Plugins.all.length === 0
        width: parent.width
        spacing: 10
        topPadding: 24
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "extension"; size: 48; color: Theme.colOnSurfaceVariant }
        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "No plugins yet"; font.pixelSize: 18 }
        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.colOnSurfaceVariant
            font.weight: Font.Normal
            text: "Press New plugin to get a working starter you can change, or put a plugin folder in ~/.config/nullroot/plugins."
        }
    }

    // ── installed ──
    Repeater {
        model: Plugins.all
        Rectangle {
            id: card
            required property var modelData
            readonly property var p: modelData
            readonly property bool on: Plugins.isEnabled(p.id)
            readonly property bool broken: !!p.error || !!Plugins.failed[p.id]
            readonly property var parts: Object.keys(page.partNames).filter(k => !!p[k])
            width: parent.width
            height: body.implicitHeight + 32
            radius: Theme.r(24)
            color: Theme.surfaceContainerLow
            border.width: on ? 1 : 0
            border.color: Theme.withAlpha(Theme.primary, 0.4)

            Column {
                id: body
                x: 16; y: 16
                width: parent.width - 32
                spacing: 12

                Item {
                    width: parent.width
                    height: 48
                    Rectangle {
                        id: ic
                        width: 48; height: 48
                        radius: Theme.r(16)
                        color: card.broken ? Theme.errorContainer : card.on ? Theme.primaryContainer : Theme.surfaceContainerHighest
                        MaterialIcon {
                            anchors.centerIn: parent
                            text: card.broken ? "extension_off" : (card.p.icon || "extension")
                            fill: card.on ? 1 : 0
                            color: card.broken ? Theme.colOnErrorContainer : card.on ? Theme.colOnPrimaryContainer : Theme.colOnSurfaceVariant
                        }
                    }
                    Column {
                        anchors { left: ic.right; leftMargin: 14; right: sw.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        StyledText {
                            width: parent.width
                            elide: Text.ElideRight
                            text: card.p.name + (card.p.version ? "  ·  " + card.p.version : "") + (card.p.author ? "  ·  " + card.p.author : "")
                            font.pixelSize: 15
                        }
                        StyledText {
                            width: parent.width
                            elide: Text.ElideRight
                            font.pixelSize: 12; font.weight: Font.Normal
                            color: card.broken ? Theme.errorColor : Theme.colOnSurfaceVariant
                            text: card.p.error ? "plugin.json has a mistake: " + card.p.error
                                : Plugins.failed[card.p.id] ? "Failed to load. Details: qs log -p " + Quickshell.shellDir.replace(Quickshell.env("HOME"), "~")
                                : (card.p.description || card.p.id)
                        }
                    }
                    M3Switch {
                        id: sw
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        visible: !card.p.error
                        checked: card.on
                        onToggled: on => Plugins.setEnabled(card.p.id, on)
                    }
                }

                // parts + missing commands
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: card.parts
                        Rectangle {
                            required property string modelData
                            height: 28
                            width: pr.implicitWidth + 20
                            radius: 14
                            color: Theme.surfaceContainerHigh
                            Row {
                                id: pr
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialIcon { text: page.partNames[modelData][1]; size: 16; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 12
                                    color: Theme.colOnSurfaceVariant
                                    text: page.partNames[modelData][0]
                                          + (modelData === "launcher" && card.p.launcher?.trigger ? "  " + card.p.launcher.trigger : "")
                                }
                            }
                        }
                    }
                    Repeater {
                        model: card.p.missing ?? []
                        Rectangle {
                            required property string modelData
                            height: 28
                            width: mr.implicitWidth + 20
                            radius: 14
                            color: Theme.errorContainer
                            StyledText { id: mr; anchors.centerIn: parent; font.pixelSize: 12; color: Theme.colOnErrorContainer; text: "needs " + modelData }
                        }
                    }
                }

                // actions
                Flow {
                    width: parent.width
                    spacing: 6
                    Chip {
                        visible: !!card.p.settings && card.on
                        size: 32; icon: "settings"; text: "Settings"
                        selected: page.expanded === card.p.id
                        onClicked: page.expanded = page.expanded === card.p.id ? "" : card.p.id
                    }
                    Chip { size: 32; icon: "folder_open"; text: "Open"; onClicked: Plugins.openFolder(card.p.id) }
                    Chip { size: 32; icon: "edit"; text: "plugin.json"; onClicked: Plugins.edit(card.p.id) }
                    Chip { visible: !!card.p.git; size: 32; icon: "update"; text: "Update"; onClicked: Plugins.update(card.p.id) }
                    Chip {
                        size: 32
                        icon: "delete"
                        text: page.confirmRemove === card.p.id ? "Sure? Click again" : "Remove"
                        selected: page.confirmRemove === card.p.id
                        onClicked: {
                            if (page.confirmRemove === card.p.id) { page.confirmRemove = ""; Plugins.remove(card.p.id) }
                            else page.confirmRemove = card.p.id
                        }
                    }
                }

                // the plugin's own settings
                Loader {
                    width: parent.width
                    active: page.expanded === card.p.id && card.on && !!card.p.settings
                    Component.onCompleted: reload()
                    onActiveChanged: reload()
                    function reload() {
                        if (active) setSource(Plugins.file(card.p, "settings"), { plugin: Plugins.api(card.p.id) })
                    }
                    onStatusChanged: if (status === Loader.Error) Plugins.markFailed(card.p.id, "settings")
                }
            }
        }
    }

    // ── how-to ──
    SettingGroup {
        title: "Make your own"
        SettingRow {
            icon: "menu_book"
            title: "How plugins work"
            sub: "A folder with plugin.json plus a QML file per part. Parts get a plugin object (get / set / notify / daemon) and can use NullRoot's Theme and components. Full guide: plugins/template/README.md"
            clickable: true
            onClicked: Quickshell.execDetached(["xdg-open", Quickshell.shellDir + "/plugins/template/README.md"])
        }
        SettingRow {
            icon: "terminal"
            title: "From the terminal"
            sub: Quickshell.shellDir.replace(Quickshell.env("HOME"), "~") + "/scripts/plugin.py new \"Name\" bar desktop · install <url> · list · remove <id>\nqs -p " + Quickshell.shellDir.replace(Quickshell.env("HOME"), "~") + " ipc call plugins enable <id>"
        }
    }
}
