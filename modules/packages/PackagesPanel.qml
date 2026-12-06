import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Install / remove apps (Super+Shift+I). Search the Arch repos and the AUR,
// or browse what you installed. Install / Remove opens a terminal with the
// pacman (or yay) command, so you see the password prompt and questions.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-packages"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../../scripts/packages.py").toString().replace(/^file:\/\//, ""))
    readonly property string nrOpen: Quickshell.shellDir + "/scripts/nr-open"
    property string tab: "search"          // search | installed
    property var found: []
    property var mine: []
    property bool loading: finder.running || lister.running
    readonly property string q: search.text.trim()
    readonly property var rows: tab === "search" ? found
        : mine.filter(p => !q || (p.name + " " + p.desc).toLowerCase().includes(q.toLowerCase()))

    function find() {
        if (tab !== "search") return
        if (q.length < 2) { found = []; return }
        finder.running = false
        finder.command = ["python3", "-I", script, "search", q]
        finder.running = true
    }
    function listMine() { lister.running = true }
    function act(p, action) {
        cmdProc.pkg = p
        cmdProc.command = ["python3", "-I", script, "cmd", action, p.name, p.aur ? "aur" : ""]
        cmdProc.running = true
    }

    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: { try { win.found = JSON.parse(text) } catch (e) { win.found = [] } } }
    }
    Process {
        id: lister
        command: ["python3", "-I", win.script, "installed"]
        stdout: StdioCollector { onStreamFinished: { try { win.mine = JSON.parse(text) } catch (e) { win.mine = [] } } }
    }
    Process {
        id: cmdProc
        property var pkg
        stdout: StdioCollector {
            onStreamFinished: {
                const c = text.trim()
                if (!c) return
                Quickshell.execDetached([win.nrOpen, "terminal", "-e", "sh", "-c",
                    c + "; echo; read -p 'Done. Press Enter to close' _"])
                recheck.n = 0; recheck.start()
            }
        }
    }
    // after an install / remove, look again for a minute so the badges update
    Timer { id: recheck; interval: 5000; repeat: true; property int n: 0
        onTriggered: { win.listMine(); win.find(); if (++n > 12) stop() } }
    Timer { id: debounce; interval: 350; onTriggered: win.find() }

    Springy {
        id: spring
        open: Ui.panel === "packages"
        onOpenChanged: if (open) {
            if (Ui.pkgQuery) { win.tab = "search"; search.text = Ui.pkgQuery; Ui.pkgQuery = ""; win.find() }
            search.forceActiveFocus(); win.listMine(); list.currentIndex = 0
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.4 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 48, 720)
        height: Math.min(parent.height * 0.78, 640)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.11 - (1 - spring.value) * 24
        opacity: Math.min(1, spring.value)
        scale: 0.92 + 0.08 * spring.value
        radius: Theme.r(28)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        MouseArea { anchors.fill: parent }

        Column {
            id: top
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 10
            Rectangle {
                width: parent.width; height: 54
                radius: 27
                color: Theme.surfaceContainerHigh
                MaterialIcon { id: sicon; x: 18; anchors.verticalCenter: parent.verticalCenter; text: win.tab === "search" ? "travel_explore" : "inventory_2"; color: Theme.colOnSurfaceVariant }
                TextInput {
                    id: search
                    anchors { left: sicon.right; leftMargin: 12; right: spin.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily; font.pixelSize: 16
                    clip: true
                    onTextChanged: { list.currentIndex = 0; debounce.restart() }
                    Text {
                        visible: !search.text
                        text: win.tab === "search" ? "Search apps to install (repos + AUR)" : "Filter your installed apps"
                        color: Theme.colOnSurfaceVariant; font: search.font
                    }
                    Keys.onPressed: e => {
                        const p = win.rows[list.currentIndex]
                        if (e.key === Qt.Key_Escape) Ui.close()
                        else if (e.key === Qt.Key_Tab) { win.tab = win.tab === "search" ? "installed" : "search"; win.find() }
                        else if (e.key === Qt.Key_Down) list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                        else if (e.key === Qt.Key_Up) list.currentIndex = Math.max(0, list.currentIndex - 1)
                        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && p) win.act(p, p.installed ? "remove" : "install")
                        else return
                        e.accepted = true
                    }
                }
                WavyCircle {
                    id: spin
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    width: 26; height: 26
                    visible: win.loading
                    indeterminate: true; thickness: 3; amplitude: 0.8
                }
            }
            Row {
                spacing: 8
                Chip { icon: "search"; text: "Find new"; filled: win.tab === "search"; onClicked: { win.tab = "search"; win.find(); search.forceActiveFocus() } }
                Chip { icon: "inventory_2"; text: "Installed (" + win.mine.length + ")"; filled: win.tab === "installed"; onClicked: { win.tab = "installed"; search.forceActiveFocus() } }
            }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: hint.top; margins: 10; topMargin: 8 }
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: win.rows
            highlightMoveDuration: 0
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool sel: ListView.isCurrentItem
                width: list.width
                height: 64
                radius: Theme.r(18)
                color: sel ? Theme.secondaryContainer : rowMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; onEntered: list.currentIndex = row.index }
                Rectangle {
                    id: ic
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 40; radius: 20
                    color: row.modelData.aur ? Theme.tertiaryContainer : Theme.primaryContainer
                    MaterialIcon {
                        anchors.centerIn: parent
                        text: row.modelData.aur ? "deployed_code_account" : "package_2"
                        fill: 1; size: 20
                        color: row.modelData.aur ? Theme.colOnTertiaryContainer : Theme.colOnPrimaryContainer
                    }
                }
                Column {
                    anchors { left: ic.right; leftMargin: 12; right: btn.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Row {
                        spacing: 8
                        StyledText { text: row.modelData.name; font.pixelSize: 15; font.weight: Font.DemiBold; color: row.sel ? Theme.colOnSecondaryContainer : Theme.colOnSurface }
                        Rectangle {
                            visible: !!row.modelData.repo
                            anchors.verticalCenter: parent.verticalCenter
                            height: 20; width: rl.implicitWidth + 14; radius: 10
                            color: row.modelData.aur ? Theme.tertiary : Theme.surfaceContainerHighest
                            StyledText { id: rl; anchors.centerIn: parent; text: row.modelData.repo.toUpperCase(); font.pixelSize: 10; font.weight: Font.Bold
                                         color: row.modelData.aur ? Theme.colOnTertiary : Theme.colOnSurfaceVariant }
                        }
                        StyledText { anchors.verticalCenter: parent.verticalCenter; text: row.modelData.version + (row.modelData.size ? " · " + row.modelData.size : ""); font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                    }
                    StyledText {
                        width: parent.width
                        text: row.modelData.desc
                        elide: Text.ElideRight
                        font.pixelSize: 12; font.weight: Font.Normal
                        color: Theme.colOnSurfaceVariant
                    }
                }
                Chip {
                    id: btn
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    icon: row.modelData.installed ? "delete" : "download"
                    text: row.modelData.installed ? "Remove" : "Install"
                    filled: !row.modelData.installed
                    onClicked: win.act(row.modelData, row.modelData.installed ? "remove" : "install")
                }
            }
            StyledText {
                anchors.centerIn: parent
                visible: list.count === 0
                width: list.width - 40
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: win.loading ? "Looking…"
                    : win.tab === "search" ? (win.q.length < 2 ? "Type an app name, like obsidian, spotify, discord" : "Nothing found for “" + win.q + "”")
                    : "Nothing matches"
                color: Theme.colOnSurfaceVariant
            }
        }
        StyledText {
            id: hint
            anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
            text: "Enter installs or removes  ·  Tab switches  ·  a terminal asks for your password"
            font.pixelSize: 11; color: Theme.colOnSurfaceVariant
        }
    }
}
