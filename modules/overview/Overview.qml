import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../config"
import "../../components"
import "../../services"
import "../launcher"

// Workspace overview: every workspace with live previews, over your blurred wallpaper.
//   Super+Tab: the window switcher. Opens on your previous window; keep
//              Super held and tap Tab (Shift+Tab back), use the arrows or the mouse,
//              let go of Super to go there. Windows are in the order you last used them.
//              Hyprland's "nullroot-switch" keys (system/hyprland/keys.lua) send the
//              taps and the letting go; they're turned off whenever this closes.
//   Control centre / 3-finger swipe up: the same view as an overview.
//   Either way: click a window → go to it · click a workspace → go there ·
//   drag a window onto another workspace → move it there · type to find a window ·
//   Enter goes · Esc closes
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-overview"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    Springy {
        id: spring
        open: Ui.panel === "overview"
        onOpenChanged: {
            if (open) {
                Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces()
                search.text = ""
                win.mouseStart = null; win.mouseLive = false
                // Alt+Tab starts on the window you used before this one
                win.sel = win.switching ? (Ui.overviewFirst < 0 ? win.picks.length - 1 : Math.min(1, win.picks.length - 1)) : -1
                search.forceActiveFocus()
            } else {
                // turn off the switcher keys, however it closed (click, Enter, another panel);
                // only if they're on, so a key mode of your own is left alone
                Ui.overviewSwitch = false
                Quickshell.execDetached(["hyprctl", "eval", 'if hl.get_current_submap() == "nullroot-switch" then hl.dispatch(hl.dsp.submap("reset")) end'])
            }
        }
    }
    readonly property bool switching: Ui.overviewSwitch
    Connections {
        target: Ui
        function onOverviewStep(dir) { win.step(dir) }
        function onOverviewPick() { if (spring.open && win.switching) win.commit() }
    }

    // ── what's there ──
    readonly property var mon: Hyprland.focusedMonitor
    readonly property real monW: mon ? mon.width / (mon.scale || 1) : width
    readonly property real monH: mon ? mon.height / (mon.scale || 1) : height
    readonly property int activeWs: mon?.activeWorkspace?.id ?? 1
    readonly property var windows: Hyprland.toplevels.values.filter(t => t.lastIpcObject?.workspace?.id > 0)
    readonly property int count: Math.max(Theme.workspaceCount, ...windows.map(t => t.lastIpcObject.workspace.id), activeWs)
    // most recently used first
    readonly property var recent: windows.slice().sort((a, b) => (a.lastIpcObject.focusHistoryID ?? 99) - (b.lastIpcObject.focusHistoryID ?? 99))
    readonly property string q: search.text.trim().toLowerCase()
    function matches(t) {
        if (!q) return true
        const o = t.lastIpcObject
        return (o.title ?? "").toLowerCase().includes(q) || (o.class ?? "").toLowerCase().includes(q)
    }
    readonly property var picks: recent.filter(t => matches(t))

    // ── the picked window (Tab, arrows, the mouse, or typing) ──
    property int sel: -1
    // hover picks a window only after the mouse really moves, so a pointer that
    // happens to rest on a window when this opens doesn't change the pick
    property var mouseStart: null
    property bool mouseLive: false
    function mouseMoved(p) {
        if (mouseLive) return true
        if (!mouseStart) { mouseStart = p; return false }
        mouseLive = Math.hypot(p.x - mouseStart.x, p.y - mouseStart.y) > 8
        return mouseLive
    }
    readonly property var selected: sel >= 0 && sel < picks.length ? picks[sel] : null
    function step(d) {
        if (!picks.length) return
        sel = sel < 0 ? (d > 0 ? 0 : picks.length - 1) : (sel + d + picks.length) % picks.length
    }
    function commit() {
        const t = selected ?? (q ? picks[0] : null)
        if (t) goWindow(t); else Ui.close()
    }
    onQChanged: sel = q && picks.length ? 0 : -1

    // ── doing it ──
    function dsp(code) { Quickshell.execDetached(["hyprctl", "dispatch", code]) }
    function addr(t) { const a = String(t.address); return a.startsWith("0x") ? a : "0x" + a }
    // close first: Hyprland won't move focus while this holds the keyboard
    property string pending: ""
    function later(code) { pending = code; Ui.close(); afterClose.restart() }
    Timer { id: afterClose; interval: 60; onTriggered: { win.dsp(win.pending); win.pending = "" } }
    function goWindow(t) { later('hl.dsp.focus({ window = "address:' + addr(t) + '" })') }
    function goWorkspace(id) { later("hl.dsp.focus({ workspace = " + id + " })") }
    function moveTo(t, id) {
        dsp('hl.dsp.window.move({ workspace = ' + id + ', window = "address:' + addr(t) + '", follow = false })')
        refresh.restart()
    }
    Timer { id: refresh; interval: 250; onTriggered: Hyprland.refreshToplevels() }
    function iconOf(o) { return (DesktopEntries.heuristicLookup(o?.class ?? "")?.icon) ?? (o?.class ?? "") }
    function nameOf(o) { return DesktopEntries.heuristicLookup(o?.class ?? "")?.name ?? (o?.class || "Window") }

    // ── size: rows of workspaces that fit the screen ──
    readonly property int cols: count <= 3 ? count : count <= 4 ? 2 : count <= 9 ? 3 : 4
    readonly property int rows: Math.ceil(count / cols)
    readonly property real gap: 18
    readonly property real cellW: Math.max(120, Math.min(
        (width * 0.86 - (cols - 1) * gap) / cols,
        ((height - 300) / rows - gap) * monW / monH,
        520))
    readonly property real scaleF: cellW / monW
    readonly property real cellH: monH * scaleF

    // ── backdrop: your wallpaper, blurred ──
    Item {
        anchors.fill: parent
        opacity: Math.min(1, spring.value * 1.2)
        Image {
            id: wall
            anchors.fill: parent
            source: spring.shown ? "file://" + Wallpapers.still : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(win.width / 2, win.height / 2)
            asynchronous: true
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: wall
            blurEnabled: true; blur: 1.0; blurMax: 48
            saturation: 0.2; brightness: -0.08
        }
        Rectangle { anchors.fill: parent; color: Theme.withAlpha(Theme.surface, 0.5) }
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Column {
        id: content
        anchors.centerIn: parent
        spacing: 22
        opacity: Math.min(1, spring.value * 1.4)
        scale: 0.94 + 0.06 * spring.value

        // search
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 460; height: 52
            radius: 26
            color: Theme.surfaceContainerHigh
            border.width: search.text ? 2 : 1
            border.color: search.text ? Theme.primary : Theme.withAlpha(Theme.outlineVariant, 0.7)
            MaterialIcon { id: sicon; anchors.left: parent.left; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: win.switching ? "swap_horiz" : "search"; color: Theme.colOnSurfaceVariant }
            TextInput {
                id: search
                anchors.left: sicon.right; anchors.leftMargin: 12; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
                color: Theme.colOnSurface
                font.family: Theme.fontFamily; font.pixelSize: 15
                clip: true
                Text { visible: !search.text; text: win.switching ? "Switch window, or type to find one" : "Find a window"; color: Theme.colOnSurfaceVariant; font: search.font }
                Keys.onEscapePressed: Ui.close()
                Keys.onReturnPressed: win.commit()
                Keys.onEnterPressed: win.commit()
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Tab || e.key === Qt.Key_Down) { win.step(1); e.accepted = true }
                    else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Up) { win.step(-1); e.accepted = true }
                    // left / right move the text cursor while you type
                    else if (!search.text && e.key === Qt.Key_Right) { win.step(1); e.accepted = true }
                    else if (!search.text && e.key === Qt.Key_Left) { win.step(-1); e.accepted = true }
                }
                // letting go of Super goes to the picked window (Hyprland tells us too,
                // through "overview pick"; whichever comes first wins)
                Keys.onReleased: e => {
                    if (win.switching && [Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R].includes(e.key)) { win.commit(); e.accepted = true }
                }
            }
        }

        // workspaces, in centred rows
        Column {
            id: grid
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: win.gap
            Repeater {
                model: win.rows
                Row {
                    id: rowItem
                    required property int index
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: win.gap
                    Repeater {
                        model: Math.min(win.cols, win.count - rowItem.index * win.cols)
                        Item {
                            id: cell
                            required property int index
                            readonly property int wsId: rowItem.index * win.cols + index + 1
                            readonly property var wins: win.windows.filter(t => t.lastIpcObject.workspace.id === wsId)
                            readonly property bool active: wsId === win.activeWs
                            readonly property bool dropHere: dragArea.dragging && dragArea.overWs === wsId
                            width: win.cellW; height: win.cellH
                            Component.onCompleted: dragArea.cells[wsId] = cell
                            Component.onDestruction: if (dragArea.cells[wsId] === cell) delete dragArea.cells[wsId]

                            // a little desktop: your wallpaper
                            ClippingRectangle {
                                anchors.fill: parent
                                radius: Theme.r(18)
                                color: Theme.surfaceContainer
                                Image {
                                    anchors.fill: parent
                                    source: spring.shown ? "file://" + Wallpapers.still : ""
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize: Qt.size(560, 320)
                                    asynchronous: true
                                    opacity: cell.wins.length ? 0.55 : 0.35
                                }
                                Rectangle { anchors.fill: parent; color: cellMouse.containsMouse ? Theme.withAlpha(Theme.primary, 0.12) : "transparent" }
                            }
                            MouseArea { id: cellMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.goWorkspace(cell.wsId) }

                            // its windows, where they are on the screen
                            Item {
                                anchors.fill: parent
                                clip: true
                                Repeater {
                                    model: cell.wins
                                    Item {
                                        id: tile
                                        required property var modelData
                                        readonly property var o: modelData.lastIpcObject
                                        readonly property var wmon: Hyprland.monitors.values.find(m => m.id === o.monitor) ?? win.mon
                                        readonly property bool hit: win.matches(modelData)
                                        readonly property bool picked: win.selected === modelData
                                        x: ((o.at?.[0] ?? 0) - (wmon?.x ?? 0)) * win.scaleF
                                        y: ((o.at?.[1] ?? 0) - (wmon?.y ?? 0)) * win.scaleF
                                        width: Math.max(28, (o.size?.[0] ?? 100) * win.scaleF)
                                        height: Math.max(28, (o.size?.[1] ?? 100) * win.scaleF)
                                        z: picked ? 3 : o.floating ? 2 : 1
                                        // the picked one stands out: the others fade back
                                        opacity: !hit ? 0.25 : win.selected && !picked ? 0.45 : 1
                                        Behavior on opacity { NumberAnimation { duration: Theme.dur(140) } }

                                        ClippingRectangle {
                                            anchors.fill: parent
                                            radius: Theme.r(10)
                                            color: Theme.surfaceContainerHighest
                                            ScreencopyView {
                                                id: shot
                                                anchors.fill: parent
                                                captureSource: spring.shown ? tile.modelData.wayland : null
                                                live: spring.open
                                                constraintSize: Qt.size(tile.width * 1.5, tile.height * 1.5)
                                            }
                                            AppIcon {
                                                anchors.centerIn: parent
                                                size: Math.min(44, parent.height * 0.4)
                                                entry: ({ icon: win.iconOf(tile.o), name: tile.o.class ?? "?" })
                                                visible: !shot.hasContent
                                                opacity: 0.9
                                            }
                                        }
                                        // ring, drawn inside: picked, hovered or found
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: Theme.r(10)
                                            color: tile.picked ? Theme.withAlpha(Theme.primary, 0.12) : "transparent"
                                            border.width: tile.picked ? 4 : 2
                                            border.color: Theme.primary
                                            visible: tile.picked || tileMouse.containsMouse || (win.q !== "" && tile.hit)
                                        }
                                        // the picked window's name, on it
                                        Rectangle {
                                            visible: tile.picked && tile.width > 90
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.top: parent.top; anchors.topMargin: 10
                                            width: Math.min(tile.width - 20, pickName.implicitWidth + 24); height: 26
                                            radius: 13
                                            color: Theme.primary
                                            StyledText {
                                                id: pickName
                                                anchors.centerIn: parent
                                                width: Math.min(implicitWidth, parent.width - 24)
                                                elide: Text.ElideRight
                                                text: win.nameOf(tile.o)
                                                font.pixelSize: 12; font.weight: Font.Bold
                                                color: Theme.colOnPrimary
                                            }
                                        }
                                        // app icon badge
                                        AppIcon {
                                            visible: tile.width > 70 && tile.height > 50
                                            anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 6
                                            size: Math.min(26, tile.height * 0.3)
                                            entry: ({ icon: win.iconOf(tile.o), name: tile.o.class ?? "?" })
                                        }
                                        MouseArea {
                                            id: tileMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                            drag.target: ghost
                                            drag.threshold: 6
                                            onPressed: m => {
                                                const p = tile.mapToItem(win.contentItem, 0, 0)
                                                ghost.x = p.x; ghost.y = p.y
                                                ghost.width = tile.width; ghost.height = tile.height
                                            }
                                            onPositionChanged: m => {
                                                if (drag.active) { dragArea.dragging = true; dragArea.track(mapToItem(win.contentItem, m.x, m.y)); return }
                                                if (win.mouseMoved(mapToItem(win.contentItem, m.x, m.y)) && tile.hit) win.sel = win.picks.indexOf(tile.modelData)
                                            }
                                            onReleased: {
                                                if (dragArea.dragging) {
                                                    if (dragArea.overWs > 0 && dragArea.overWs !== tile.o.workspace.id) win.moveTo(tile.modelData, dragArea.overWs)
                                                    dragArea.dragging = false
                                                }
                                            }
                                            onClicked: if (!dragArea.dragging) win.goWindow(tile.modelData)
                                        }
                                    }
                                }
                            }

                            // number badge
                            Rectangle {
                                x: 10; y: 10
                                height: 28; width: badge.implicitWidth + 20
                                radius: 14
                                color: cell.active ? Theme.primary : Theme.withAlpha(Theme.surfaceContainerHighest, 0.92)
                                z: 5
                                Row {
                                    id: badge
                                    anchors.centerIn: parent
                                    spacing: 6
                                    StyledText { text: cell.wsId; font.pixelSize: 13; font.weight: Font.Bold; color: cell.active ? Theme.colOnPrimary : Theme.colOnSurface; anchors.verticalCenter: parent.verticalCenter }
                                    StyledText {
                                        visible: cell.wins.length > 0
                                        text: cell.wins.length === 1 ? "1 window" : cell.wins.length + " windows"
                                        font.pixelSize: 11
                                        color: cell.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }
                            // outline: where you are, or where a dragged window will land
                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.r(18)
                                color: "transparent"
                                readonly property bool holdsPick: win.selected !== null && win.selected.lastIpcObject?.workspace?.id === cell.wsId
                                // a dragged window landing here, or the picked window's workspace; else where you are
                                border.width: cell.dropHere || holdsPick ? 3 : cell.active && !win.selected ? 2 : 1
                                border.color: cell.dropHere || holdsPick || (cell.active && !win.selected) ? Theme.primary : Theme.withAlpha(Theme.outlineVariant, 0.5)
                                z: 4
                            }
                        }
                    }
                }
            }
        }

        // the picked window, or what you can do
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 48
            width: Math.min(win.width * 0.8, footer.implicitWidth + 32)
            radius: 24
            color: Theme.surfaceContainerHigh
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.6)
            Behavior on width { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
            Row {
                id: footer
                anchors.centerIn: parent
                spacing: 14
                // the picked window
                Row {
                    visible: win.selected !== null
                    spacing: 10
                    anchors.verticalCenter: parent.verticalCenter
                    AppIcon { size: 24; anchors.verticalCenter: parent.verticalCenter; entry: ({ icon: win.iconOf(win.selected?.lastIpcObject), name: win.selected?.lastIpcObject?.class ?? "?" }) }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.nameOf(win.selected?.lastIpcObject)
                        font.pixelSize: 13; font.weight: Font.Bold
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, win.width * 0.35)
                        elide: Text.ElideRight
                        text: win.selected?.lastIpcObject?.title ?? ""
                        font.pixelSize: 13; color: Theme.colOnSurfaceVariant
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "on " + (win.selected?.lastIpcObject?.workspace?.id ?? "")
                        font.pixelSize: 11; color: Theme.primary
                    }
                }
                // keys
                Repeater {
                    model: win.selected !== null
                        ? (win.switching ? [["Tab", "next"], ["Super", "let go to switch"], ["Esc", "cancel"]] : [["Enter", "go"], ["Esc", "close"]])
                        : [["Tab", "pick a window"], ["Enter", "go"], ["Drag", "move to a workspace"], ["Esc", "close"]]
                    Row {
                        required property var modelData
                        spacing: 6
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            height: 24; width: Math.max(24, keyText.implicitWidth + 14)
                            radius: 8
                            color: Theme.surfaceContainerHighest
                            border.width: 1; border.color: Theme.withAlpha(Theme.outlineVariant, 0.8)
                            StyledText { id: keyText; anchors.centerIn: parent; text: modelData[0]; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        StyledText { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                    }
                }
            }
        }
    }

    // which workspace the dragged window is over
    QtObject {
        id: dragArea
        property bool dragging: false
        property int overWs: 0
        property var cells: ({})
        function track(p) {
            let id = 0
            for (const k in cells) {
                const c = cells[k]
                const lp = c.mapFromItem(win.contentItem, p.x, p.y)
                if (lp.x >= 0 && lp.y >= 0 && lp.x <= c.width && lp.y <= c.height) { id = Number(k); break }
            }
            overWs = id
        }
    }
    // the window you drag
    Rectangle {
        id: ghost
        visible: dragArea.dragging
        radius: Theme.r(10)
        color: Theme.withAlpha(Theme.primary, 0.35)
        border.width: 2; border.color: Theme.primary
        z: 100
    }
}
