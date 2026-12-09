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
// AppImages tab: apps that only come as an AppImage, kept like packages by
// NullRoot-Apps (scripts/nullroot-apps, github.com/prabhu-mishra/NullRoot-Apps):
// one file and one launcher each, updated in place, undo, the AppImageHub catalogue.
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
    property string tab: "search"          // search | installed | appimages
    property var found: []
    property var mine: []
    property bool loading: finder.running || lister.running
    readonly property string q: search.text.trim()
    readonly property var rows: tab === "appimages" ? [] : tab === "search" ? found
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

    // ── AppImages ──
    readonly property string aiScript: Quickshell.shellDir + "/scripts/nullroot-apps"
    property var aiApps: []
    property var aiFound: []
    property real aiChecked: 0                 // last update check (ms)
    property string aiStatus: ""              // what the running job is doing
    property int aiProgress: -1
    property string aiMsg: ""                 // how the last job went
    property bool aiMsgBad: false
    property string aiSourceFor: ""           // the app the search box is asking an update source for
    property string aiAsk: ""                 // an AppImage that was double-clicked: Add or Run once?
    property var aiHub: []                    // AppImageHub catalogue results
    property string aiHubFor: ""
    readonly property bool aiBusy: aiJob.running || aiLister.running
    readonly property int aiUpdates: aiApps.filter(a => a.update?.available).length
    readonly property var aiShown: aiApps.filter(a => !q || aiSourceFor || (a.name + " " + (a.comment ?? "")).toLowerCase().includes(q.toLowerCase()))
    function aiList(check) {
        if (aiLister.running) return
        aiLister.command = ["python3", "-I", aiScript, check ? "check" : "list"]
        aiLister.running = true
        if (check) aiChecked = Date.now()
    }
    function aiRun(args, done) {
        if (aiJob.running) return
        aiMsg = ""; aiStatus = "Working…"; aiProgress = -1
        aiJob.done = done ?? ""
        aiJob.cmd = args[0] + (args[1] === "--all" ? "-all" : "")
        aiJob.command = ["python3", "-I", aiScript].concat(args)
        aiJob.running = true
    }
    // Enter in the search box on this tab: a path, link or GitHub page is added
    function aiEnter() {
        const t = q
        if (aiSourceFor) { if (t) aiRun(["source", aiSourceFor, t], "check"); aiSourceFor = ""; search.text = ""; return }
        if (/^(~|\/|file:\/\/|https?:\/\/|(www\.)?github\.com\/)/.test(t)) { aiRun(["add", t], "check"); search.text = "" }
        else if (t.trim()) aiFind(t.trim())
    }
    // the AppImageHub catalogue
    function aiFind(t) {
        if (aiSearcher.running) return
        aiHubFor = t; aiHub = []
        aiSearcher.command = ["python3", "-I", aiScript, "search", t]
        aiSearcher.running = true
    }
    // from IPC (a double-clicked AppImage, or a link): a file asks first, a link is added
    function aiTake(t) {
        detail = null; tab = "appimages"
        if (/^(~|\/|file:\/\/)/.test(t)) aiAsk = t.replace(/^file:\/\//, "")
        else if (/^(https:\/\/|(www\.)?github\.com\/)/.test(t)) aiRun(["add", t], "check")
        else aiFind(t)                         // words: the catalogue
    }
    Process {
        id: aiSearcher
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim()
                if (t.startsWith("error")) { win.aiMsg = t.slice(6); win.aiMsgBad = true; return }
                try { win.aiHub = JSON.parse(t) } catch (e) { win.aiHub = [] }
            }
        }
    }
    function aiWhere(a) {
        const s = a.source
        if (!s) return "no update source"
        return s.kind === "github" ? "updates from github.com/" + s.repo : "updates from " + (s.url.split("/")[2] ?? "its website")
    }
    function aiSize(b) { return b > 1048576 ? Math.round(b / 1048576) + " MB" : Math.round(b / 1024) + " KB" }
    Process {
        id: aiLister
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); win.aiApps = d.apps; win.aiFound = d.found } catch (e) {} } }
    }
    Process {
        id: aiJob
        property string done: ""
        property string cmd: ""
        stdout: SplitParser {
            onRead: l => {
                const sp = l.indexOf(" "), k = sp < 0 ? l : l.slice(0, sp), v = sp < 0 ? "" : l.slice(sp + 1)
                if (k === "status") win.aiStatus = v
                else if (k === "progress") win.aiProgress = Number(v)
                else if (k === "error") { win.aiMsg = v; win.aiMsgBad = true }
                else if (k === "ok") {
                    let r = {}
                    try { r = JSON.parse(v) } catch (e) {}
                    win.aiMsgBad = false
                    const c = aiJob.cmd
                    win.aiMsg = c === "add" ? (r.replaced ? r.name + " is updated: still one app, one launcher" : r.name + " is in your apps now" + (r.command ? " (and the " + r.command.split("/").pop() + " command)" : ""))
                              : c === "update" ? r.name + " is updated" + (r.version ? " to " + r.version : "") + ". If it doesn't work, Undo goes back"
                              : c === "update-all" ? (r.updated?.length ? "Updated " + r.updated.join(", ") : "") + (r.failed?.length ? (r.updated?.length ? ". " : "") + "Couldn't update " + r.failed.join(", ") : "")
                              : c === "undo" ? r.name + " is back to " + (r.version || "the earlier version")
                              : c === "remove" ? r.name + " is removed (the file is in the Trash)"
                              : c === "source" ? "Updates will come from github.com/" + r.repo : "Done"
                    if (c === "update-all" && r.failed?.length) win.aiMsgBad = true
                }
            }
        }
        onExited: { win.aiStatus = ""; win.aiProgress = -1; win.aiList(aiJob.done === "check") }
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
        function onPkgTabChanged() { if (spring.open && Ui.pkgTab) { win.detail = null; win.tab = Ui.pkgTab; Ui.pkgTab = "" } }
        function onPkgAppImageChanged() { if (spring.open && Ui.pkgAppImage) { win.aiTake(Ui.pkgAppImage); Ui.pkgAppImage = "" } }
        function onPkgInfoChanged() { if (spring.open && Ui.pkgInfo) { win.openInfo({ name: Ui.pkgInfo, aur: false, source: "" }); Ui.pkgInfo = "" } }
        function onPkgQueryChanged() { if (spring.open && Ui.pkgQuery) { win.detail = null; win.tab = "search"; search.text = Ui.pkgQuery; Ui.pkgQuery = ""; win.find() } }
    }
    Springy {
        id: spring
        open: Ui.panel === "packages"
        onOpenChanged: if (open) {
            win.detail = null
            if (Ui.pkgInfo) { win.openInfo({ name: Ui.pkgInfo, aur: false, source: "" }); Ui.pkgInfo = "" }
            if (Ui.pkgTab) { win.tab = Ui.pkgTab; Ui.pkgTab = "" }
            win.aiAsk = ""
            if (Ui.pkgAppImage) { win.aiTake(Ui.pkgAppImage); Ui.pkgAppImage = "" }
            win.aiList(Date.now() - win.aiChecked > 6 * 3600000)   // look for updates now and then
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
                        text: win.tab === "search" ? "Search apps to install (repos + AUR)"
                            : win.tab === "appimages" ? (win.aiSourceFor ? "Paste the app's GitHub page, then Enter" : "Search AppImages (Enter), or paste a file, link or GitHub page")
                            : "Filter your installed apps"
                        color: Theme.colOnSurfaceVariant; font: search.font
                    }
                    Keys.onPressed: e => {
                        const p = win.rows[list.currentIndex]
                        if (e.key === Qt.Key_Escape) { if (win.detail) win.closeInfo(); else Ui.close() }
                        else if (e.key === Qt.Key_I && (e.modifiers & Qt.ControlModifier) && p) { if (win.detail) win.closeInfo(); else win.openInfo(p) }
                        else if (e.key === Qt.Key_Tab) { win.tab = win.tab === "search" ? "installed" : win.tab === "installed" ? "appimages" : "search"; win.aiSourceFor = ""; win.find() }
                        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && win.tab === "appimages") win.aiEnter()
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
                Chip {
                    icon: "deployed_code"
                    text: "AppImages (" + win.aiApps.length + ")" + (win.aiUpdates ? " · " + win.aiUpdates + " update" + (win.aiUpdates > 1 ? "s" : "") : "")
                    filled: win.tab === "appimages"
                    onClicked: { win.tab = "appimages"; win.detail = null; search.forceActiveFocus() }
                }
            }
        }

        ListView {
            id: list
            visible: win.tab !== "appimages"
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
        // ── AppImages ──
        Flickable {
            id: aiView
            visible: win.tab === "appimages" && !win.detail
            anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: hint.top; margins: 10; topMargin: 8 }
            clip: true
            contentHeight: aiCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: aiCol
                width: parent.width
                spacing: 8

                // a job running: what, and how far
                Rectangle {
                    visible: win.aiStatus !== ""
                    width: parent.width; height: 52; radius: Theme.r(16)
                    color: Theme.secondaryContainer
                    WavyCircle { id: aiSpin; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; indeterminate: win.aiProgress < 0; value: Math.max(0, win.aiProgress) / 100; thickness: 3; amplitude: 0.8 }
                    StyledText { anchors { left: aiSpin.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                 text: win.aiStatus + (win.aiProgress >= 0 ? "  " + win.aiProgress + "%" : ""); elide: Text.ElideRight; color: Theme.colOnSecondaryContainer; font.pixelSize: 13 }
                }
                // how the last one went
                Rectangle {
                    visible: win.aiMsg !== "" && win.aiStatus === ""
                    width: parent.width; height: aiMsgText.implicitHeight + 20; radius: Theme.r(16)
                    color: win.aiMsgBad ? Theme.errorContainer : Theme.primaryContainer
                    MaterialIcon { id: aiMsgIc; x: 14; y: 10; text: win.aiMsgBad ? "error" : "check_circle"; size: 18; fill: 1; color: win.aiMsgBad ? Theme.colOnErrorContainer : Theme.colOnPrimaryContainer }
                    StyledText { id: aiMsgText; anchors { left: aiMsgIc.right; leftMargin: 8; right: parent.right; rightMargin: 14; top: parent.top; topMargin: 10 }
                                 text: win.aiMsg; wrapMode: Text.Wrap; font.pixelSize: 12; color: win.aiMsgBad ? Theme.colOnErrorContainer : Theme.colOnPrimaryContainer }
                }

                // a double-clicked AppImage: add it, or just run it this once
                Rectangle {
                    visible: win.aiAsk !== ""
                    width: parent.width; height: askCol.implicitHeight + 32; radius: Theme.r(22)
                    color: Theme.surfaceContainerHighest
                    border.width: 1; border.color: Theme.primary
                    Column {
                        id: askCol
                        x: 18; y: 16; width: parent.width - 36
                        spacing: 10
                        StyledText { width: parent.width; text: "Add " + win.aiAsk.split("/").pop() + " to your apps?"; wrapMode: Text.Wrap; font.pixelSize: 16; font.weight: Font.DemiBold; color: Theme.primary }
                        StyledText { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                            text: "It goes in your app menu with its icon, and it's updated when a new version comes. Only add apps from their real website." }
                        Row {
                            spacing: 8
                            Chip { icon: "add"; text: "Add"; filled: true; onClicked: { win.aiRun(["add", win.aiAsk], "check"); win.aiAsk = "" } }
                            Chip { icon: "play_arrow"; text: "Run once"; onClicked: { Quickshell.execDetached(["sh", "-c", 'chmod +x "$1" && exec "$1"', "sh", win.aiAsk]); win.aiAsk = ""; Ui.close() } }
                            Chip { icon: "close"; text: "Cancel"; onClicked: win.aiAsk = "" }
                        }
                    }
                }

                // the AppImageHub catalogue (Enter in the search box)
                Item {
                    visible: win.aiHubFor !== ""
                    width: parent.width; height: 32
                    StyledText { x: 6; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
                        text: aiSearcher.running ? "Searching the AppImage catalogue…" : win.aiHub.length ? "From the AppImage catalogue (appimage.github.io)" : "Nothing in the AppImage catalogue for “" + win.aiHubFor + "”" }
                    IconButton {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        icon: "close"; size: 30; onClicked: { win.aiHubFor = ""; win.aiHub = [] } }
                }
                Repeater {
                    model: win.aiHubFor ? win.aiHub : []
                    Rectangle {
                        id: hubRow
                        required property var modelData
                        readonly property var h: modelData
                        width: aiCol.width; height: 64; radius: Theme.r(18)
                        color: Theme.surfaceContainerHigh
                        Rectangle {
                            id: hIc
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 40; height: 40; radius: 12
                            color: hImg.status === Image.Ready ? "transparent" : Theme.secondaryContainer
                            Image { id: hImg; anchors.fill: parent; source: hubRow.h.icon; sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectFit; asynchronous: true }
                            MaterialIcon { visible: hImg.status !== Image.Ready; anchors.centerIn: parent; text: "deployed_code"; size: 20; color: Theme.colOnSecondaryContainer }
                        }
                        Column {
                            anchors { left: hIc.right; leftMargin: 12; right: hBtns.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            StyledText { width: parent.width; elide: Text.ElideRight; font.pixelSize: 14; font.weight: Font.DemiBold
                                text: hubRow.h.name + (hubRow.h.by ? "  ·  by " + hubRow.h.by : "") }
                            StyledText { width: parent.width; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; text: hubRow.h.desc }
                        }
                        Row {
                            id: hBtns
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 4
                            IconButton { visible: !!hubRow.h.repo; icon: "open_in_new"; size: 34; anchors.verticalCenter: parent.verticalCenter; onClicked: Qt.openUrlExternally("https://github.com/" + hubRow.h.repo) }
                            Chip {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: hubRow.h.added ? "check" : hubRow.h.repo ? "add" : "public"
                                text: hubRow.h.added ? "Added" : hubRow.h.repo ? "Add" : "Website"
                                filled: !hubRow.h.added && !!hubRow.h.repo
                                onClicked: hubRow.h.added ? null : hubRow.h.repo ? win.aiRun(["add", "https://github.com/" + hubRow.h.repo], "check") : Qt.openUrlExternally(hubRow.h.download)
                            }
                        }
                    }
                }

                // AppImages lying around (Downloads, Desktop…), not added yet
                StyledText { visible: win.aiFound.length > 0; x: 6; text: "Found on this computer"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary }
                Repeater {
                    model: win.aiFound
                    Rectangle {
                        required property var modelData
                        width: aiCol.width; height: 56; radius: Theme.r(18)
                        color: Theme.surfaceContainerHigh
                        Rectangle {
                            id: fIc
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 36; height: 36; radius: 18
                            color: Theme.tertiaryContainer
                            MaterialIcon { anchors.centerIn: parent; text: "download"; size: 18; color: Theme.colOnTertiaryContainer }
                        }
                        Column {
                            anchors { left: fIc.right; leftMargin: 12; right: fAdd.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            StyledText { width: parent.width; text: modelData.name; elide: Text.ElideMiddle; font.pixelSize: 13; font.weight: Font.DemiBold }
                            StyledText { text: "In " + modelData.where + "  ·  " + win.aiSize(modelData.size); font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                        }
                        Chip {
                            id: fAdd
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            icon: "add"; text: "Add"; filled: true
                            onClicked: win.aiRun(["add", modelData.path], "check")
                        }
                    }
                }

                // yours
                Item {
                    width: parent.width; height: 36
                    StyledText { x: 6; anchors.verticalCenter: parent.verticalCenter; text: "Your AppImages"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 6
                        Chip { size: 32; icon: "folder_open"; text: "Folder"; onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/Applications"]) }
                        Chip { size: 32; visible: win.aiUpdates > 1; icon: "download"; text: "Update all"; filled: true; onClicked: win.aiRun(["update", "--all"], "check") }
                        Chip { size: 32; icon: "refresh"; text: aiLister.running ? "Checking…" : "Check for updates"; onClicked: win.aiList(true) }
                    }
                }
                StyledText {
                    visible: win.aiApps.length === 0
                    width: parent.width - 12; x: 6
                    wrapMode: Text.Wrap
                    text: "For apps that only come as an AppImage. AppImages you download show up here to add, or paste a file, a download link or the app's GitHub page in the box. It goes to ~/Applications with one launcher, and when an update comes it replaces the file: no second launcher. (If the app is in the Arch repos or the AUR, that's still the better way.)"
                    font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                }
                Repeater {
                    model: win.aiShown
                    Rectangle {
                        id: aiRow
                        required property var modelData
                        readonly property var a: modelData
                        readonly property bool upd: !!a.update?.available
                        width: aiCol.width; height: 64; radius: Theme.r(18)
                        color: aiHover.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                        MouseArea { id: aiHover; anchors.fill: parent; hoverEnabled: true }
                        Rectangle {
                            id: aIc
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 40; height: 40; radius: 12
                            color: aImg.status === Image.Ready ? "transparent" : Theme.primaryContainer
                            Image { id: aImg; anchors.fill: parent; source: aiRow.a.icon ? "file://" + aiRow.a.icon : ""; sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectFit; asynchronous: true }
                            MaterialIcon { visible: aImg.status !== Image.Ready; anchors.centerIn: parent; text: "deployed_code"; size: 20; color: Theme.colOnPrimaryContainer }
                        }
                        Column {
                            anchors { left: aIc.right; leftMargin: 12; right: aBtns.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            Row {
                                spacing: 8
                                StyledText { text: aiRow.a.name; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 20; width: aBadge.implicitWidth + 14; radius: 10
                                    color: aiRow.a.missing ? Theme.errorContainer : aiRow.upd ? Theme.tertiary : Theme.surfaceContainerHighest
                                    StyledText { id: aBadge; anchors.centerIn: parent; font.pixelSize: 10; font.weight: Font.Bold
                                        text: aiRow.a.missing ? "FILE MISSING" : aiRow.upd ? "UPDATE" + (aiRow.a.update.version ? " → " + aiRow.a.update.version : "") : "APPIMAGE"
                                        color: aiRow.a.missing ? Theme.colOnErrorContainer : aiRow.upd ? Theme.colOnTertiary : Theme.colOnSurfaceVariant }
                                }
                                StyledText { anchors.verticalCenter: parent.verticalCenter; text: aiRow.a.version || ""; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                            }
                            StyledText {
                                width: parent.width; elide: Text.ElideRight; font.pixelSize: 12
                                text: win.aiWhere(aiRow.a) + (aiRow.a.update?.error ? "  ·  couldn't check: " + aiRow.a.update.error : "") + "  ·  " + win.aiSize(aiRow.a.size)
                                color: aiRow.a.update?.error ? Theme.errorColor : Theme.colOnSurfaceVariant
                            }
                        }
                        Row {
                            id: aBtns
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 4
                            Chip { visible: aiRow.upd; anchors.verticalCenter: parent.verticalCenter; icon: "download"; text: "Update"; filled: true; onClicked: win.aiRun(["update", aiRow.a.id], "check") }
                            Chip {
                                visible: !!aiRow.a.canUndo && !aiRow.upd; anchors.verticalCenter: parent.verticalCenter
                                icon: "undo"; text: "Undo" + (aiRow.a.previous?.version ? " (" + aiRow.a.previous.version + ")" : "")
                                onClicked: win.aiRun(["undo", aiRow.a.id], "")
                            }
                            Chip {
                                visible: !aiRow.a.source; anchors.verticalCenter: parent.verticalCenter
                                icon: "link"; text: "Update source"
                                onClicked: { win.aiSourceFor = aiRow.a.id; search.text = ""; search.forceActiveFocus() }
                            }
                            IconButton { icon: "play_arrow"; size: 36; anchors.verticalCenter: parent.verticalCenter; enabled_: !aiRow.a.missing; onClicked: { Quickshell.execDetached([aiRow.a.file]); Ui.close() } }
                            IconButton { icon: "delete"; size: 36; anchors.verticalCenter: parent.verticalCenter; onClicked: win.aiRun(["remove", aiRow.a.id], "") }
                        }
                    }
                }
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
            text: win.detail ? "Esc goes back"
                : win.tab === "appimages" ? "Kept in ~/Applications  ·  one launcher each  ·  updates replace the file  ·  Tab switches"
                : "Enter installs or removes  ·  Ctrl+I details  ·  Tab switches  ·  a terminal asks for your password"
            font.pixelSize: 11; color: Theme.colOnSurfaceVariant
        }
    }
}
