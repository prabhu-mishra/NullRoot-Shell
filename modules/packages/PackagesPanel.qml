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
// Each package says where it's from (official · AUR · third-party repo) and who
// put it there; the (i) button shows everything about it.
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

    // ── where a package comes from ──
    function badge(p) {
        return p.source === "official" ? "OFFICIAL" : p.source === "aur" ? "AUR"
             : p.source === "local" ? "LOCAL" : (p.repo || "third-party").toUpperCase()
    }
    function badgeIcon(p) { return p.source === "official" ? "verified" : p.source === "aur" ? "group" : p.source === "local" ? "build" : "warning" }
    function badgeBg(p) { return p.source === "official" ? Theme.primaryContainer : p.source === "aur" ? Theme.tertiary : p.source === "local" ? Theme.surfaceContainerHighest : Theme.errorContainer }
    function badgeFg(p) { return p.source === "official" ? Theme.colOnPrimaryContainer : p.source === "aur" ? Theme.colOnTertiary : p.source === "local" ? Theme.colOnSurfaceVariant : Theme.colOnErrorContainer }
    function about(p) {
        if (p.source === "official") return "From Arch's own repositories (" + (p.repo || "official") + "). Built and signed by Arch" + (p.by ? ": packaged by " + p.by + "." : ".")
        if (p.source === "aur") return "From the AUR" + (p.by ? ", maintained by " + p.by : p.orphan ? ", with no maintainer right now" : "") + ". Anyone can upload to the AUR and Arch doesn't check it: look at the PKGBUILD before you install."
        if (p.source === "local") return "Built on this computer, or no longer in the AUR."
        return "From " + (p.repo || "a repo") + ", a repository you added. It isn't Arch's own: trust it as much as you trust whoever runs it."
    }

    // ── details of one package (the (i) button) ──
    property var detail: null           // the row it opened from
    property var info: null             // packages.py info
    function openInfo(p) {
        detail = p; info = null
        infoProc.running = false
        infoProc.command = ["python3", "-I", script, "info", p.name, p.aur ? "aur" : ""]
        infoProc.running = true
    }
    function closeInfo() { detail = null; info = null; search.forceActiveFocus() }
    Process {
        id: infoProc
        stdout: StdioCollector {
            onStreamFinished: {
                let r
                try { r = JSON.parse(text) } catch (e) { r = { error: "Couldn't read this package." } }
                // not in your repos: maybe it's an AUR package (when opened by name)
                if (r.error && win.detail && !win.detail.aur && !win.detail.source) {
                    win.detail = Object.assign({}, win.detail, { aur: true })
                    win.openInfo(win.detail)
                    return
                }
                win.info = r
            }
        }
    }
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

    // asked again while it's open (ipc call packages search / info)
    Connections {
        target: Ui
        function onPkgInfoChanged() { if (spring.open && Ui.pkgInfo) { win.openInfo({ name: Ui.pkgInfo, aur: false, source: "" }); Ui.pkgInfo = "" } }
        function onPkgQueryChanged() { if (spring.open && Ui.pkgQuery) { win.detail = null; win.tab = "search"; search.text = Ui.pkgQuery; Ui.pkgQuery = ""; win.find() } }
    }
    Springy {
        id: spring
        open: Ui.panel === "packages"
        onOpenChanged: if (open) {
            win.detail = null
            if (Ui.pkgInfo) { win.openInfo({ name: Ui.pkgInfo, aur: false, source: "" }); Ui.pkgInfo = "" }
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
                        if (e.key === Qt.Key_Escape) { if (win.detail) win.closeInfo(); else Ui.close() }
                        else if (e.key === Qt.Key_I && (e.modifiers & Qt.ControlModifier) && p) { if (win.detail) win.closeInfo(); else win.openInfo(p) }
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
                    anchors { left: ic.right; leftMargin: 12; right: infoBtn.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Row {
                        spacing: 8
                        StyledText { text: row.modelData.name; font.pixelSize: 15; font.weight: Font.DemiBold; color: row.sel ? Theme.colOnSecondaryContainer : Theme.colOnSurface }
                        Rectangle {
                            visible: !!row.modelData.source
                            anchors.verticalCenter: parent.verticalCenter
                            height: 20; width: bl.implicitWidth + 12; radius: 10
                            color: win.badgeBg(row.modelData)
                            Row {
                                id: bl
                                anchors.centerIn: parent
                                spacing: 3
                                MaterialIcon { text: win.badgeIcon(row.modelData); size: 12; fill: 1; color: win.badgeFg(row.modelData); anchors.verticalCenter: parent.verticalCenter }
                                StyledText { text: win.badge(row.modelData); font.pixelSize: 10; font.weight: Font.Bold; color: win.badgeFg(row.modelData); anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.version
                                + (row.modelData.by ? "  ·  by " + row.modelData.by : row.modelData.orphan ? "  ·  orphaned" : "")
                                + (row.modelData.outOfDate ? "  ·  out of date" : "")
                                + (row.modelData.size ? "  ·  " + row.modelData.size : "")
                            font.pixelSize: 11; color: row.modelData.outOfDate ? Theme.errorColor : Theme.colOnSurfaceVariant
                        }
                    }
                    StyledText {
                        width: parent.width
                        text: row.modelData.desc
                        elide: Text.ElideRight
                        font.pixelSize: 12; font.weight: Font.Normal
                        color: Theme.colOnSurfaceVariant
                    }
                }
                IconButton {
                    id: infoBtn
                    anchors { right: btn.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    icon: "info"; size: 36
                    onClicked: win.openInfo(row.modelData)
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
        // ── one package, everything about it ──
        Rectangle {
            id: details
            visible: !!win.detail
            anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: hint.top; margins: 10; topMargin: 8 }
            radius: Theme.r(20)
            color: Theme.surfaceContainerHigh
            MouseArea { anchors.fill: parent }
            readonly property var p: win.info && !win.info.error ? Object.assign({}, win.detail ?? {}, win.info) : (win.detail ?? {})

            Item {
                id: dHead
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                height: 44
                IconButton { id: back; icon: "arrow_back"; size: 40; anchors.verticalCenter: parent.verticalCenter; onClicked: win.closeInfo() }
                Column {
                    anchors { left: back.right; leftMargin: 10; right: dAct.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    Row {
                        spacing: 8
                        StyledText { text: details.p.name ?? ""; font.pixelSize: 17; font.weight: Font.Bold }
                        Rectangle {
                            visible: !!details.p.source
                            anchors.verticalCenter: parent.verticalCenter
                            height: 20; width: dbl.implicitWidth + 12; radius: 10
                            color: win.badgeBg(details.p)
                            Row {
                                id: dbl
                                anchors.centerIn: parent
                                spacing: 3
                                MaterialIcon { text: win.badgeIcon(details.p); size: 12; fill: 1; color: win.badgeFg(details.p); anchors.verticalCenter: parent.verticalCenter }
                                StyledText { text: win.badge(details.p); font.pixelSize: 10; font.weight: Font.Bold; color: win.badgeFg(details.p); anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                    }
                    StyledText { width: parent.width; text: details.p.desc ?? ""; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                }
                Chip {
                    id: dAct
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    icon: details.p.installed ? "delete" : "download"
                    text: details.p.installed ? "Remove" : "Install"
                    filled: !details.p.installed
                    onClicked: win.act(details.p, details.p.installed ? "remove" : "install")
                }
            }

            Flickable {
                anchors { left: parent.left; right: parent.right; top: dHead.bottom; bottom: parent.bottom; margins: 12; topMargin: 10 }
                clip: true
                contentHeight: dCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: dCol
                    width: parent.width
                    spacing: 10

                    // where it's from, in words
                    Rectangle {
                        width: parent.width
                        height: aboutText.implicitHeight + 20
                        radius: Theme.r(14)
                        color: win.badgeBg(details.p)
                        MaterialIcon { id: aboutIc; x: 12; y: 10; text: win.badgeIcon(details.p); size: 18; fill: 1; color: win.badgeFg(details.p) }
                        StyledText {
                            id: aboutText
                            anchors { left: aboutIc.right; leftMargin: 8; right: parent.right; rightMargin: 12; top: parent.top; topMargin: 10 }
                            text: win.about(details.p)
                            wrapMode: Text.Wrap; font.pixelSize: 12; color: win.badgeFg(details.p)
                        }
                    }

                    StyledText {
                        visible: !win.info || !!win.info.error
                        width: parent.width
                        text: !win.info ? "Looking it up…" : (win.info.error ?? "")
                        font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                    }

                    // links
                    Flow {
                        width: parent.width
                        spacing: 6
                        visible: (win.info?.links ?? []).length > 0
                        Repeater {
                            model: win.info?.links ?? []
                            Chip {
                                required property var modelData
                                icon: modelData[0] === "PKGBUILD" ? "description" : modelData[0] === "Website" ? "language" : "open_in_new"
                                text: modelData[0]
                                onClicked: Qt.openUrlExternally(modelData[1])
                            }
                        }
                    }

                    // every detail
                    Repeater {
                        model: win.info?.rows ?? []
                        Item {
                            required property var modelData
                            width: dCol.width
                            height: Math.max(lab.implicitHeight, val.implicitHeight) + 6
                            StyledText { id: lab; width: 130; text: modelData[0]; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                            TextEdit {
                                id: val
                                x: 140; width: parent.width - 140
                                text: modelData[1]
                                readOnly: true; selectByMouse: true
                                wrapMode: Text.Wrap
                                font.family: Theme.fontFamily; font.pixelSize: 12
                                color: Theme.colOnSurface
                                selectionColor: Theme.primary; selectedTextColor: Theme.colOnPrimary
                            }
                        }
                    }
                }
            }
        }

        StyledText {
            id: hint
            anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
            text: win.detail ? "Esc goes back" : "Enter installs or removes  ·  Ctrl+I details  ·  Tab switches  ·  a terminal asks for your password"
            font.pixelSize: 11; color: Theme.colOnSurfaceVariant
        }
    }
}
