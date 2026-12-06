import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../config"
import "../../components"
import "../../services"
import "../launcher"

// Workspace overview (Super+Tab): every workspace with live previews.
//   click a window → go to it · click empty space → go to that workspace
//   drag a window onto another workspace → move it there
//   type to find a window, Enter goes to the first match · Esc closes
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
        onOpenChanged: if (open) { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces(); search.text = ""; search.forceActiveFocus() }
    }

    readonly property var mon: Hyprland.focusedMonitor
    readonly property real monW: mon ? mon.width / (mon.scale || 1) : width
    readonly property real monH: mon ? mon.height / (mon.scale || 1) : height
    readonly property int activeWs: mon?.activeWorkspace?.id ?? 1
    readonly property var windows: Hyprland.toplevels.values.filter(t => t.lastIpcObject?.workspace?.id > 0)
    readonly property int count: Math.max(Theme.workspaceCount, ...windows.map(t => t.lastIpcObject.workspace.id), activeWs)
    readonly property int cols: count <= 4 ? 2 : count <= 9 ? 3 : 4
    readonly property real cellW: Math.min((width * 0.9 - (cols - 1) * 16) / cols, 520)
    readonly property real scaleF: cellW / monW
    readonly property real cellH: monH * scaleF
    readonly property string q: search.text.trim().toLowerCase()
    function matches(t) {
        if (!q) return true
        const o = t.lastIpcObject
        return (o.title ?? "").toLowerCase().includes(q) || (o.class ?? "").toLowerCase().includes(q)
    }
    function dsp(code) { Quickshell.execDetached(["hyprctl", "dispatch", code]) }
    function addr(t) { const a = String(t.address); return a.startsWith("0x") ? a : "0x" + a }
    function goWindow(t) { dsp('hl.dsp.focus({ window = "address:' + addr(t) + '" })'); Ui.close() }
    function goWorkspace(id) { dsp("hl.dsp.focus({ workspace = " + id + " })"); Ui.close() }
    function moveTo(t, id) {
        dsp('hl.dsp.window.move({ workspace = ' + id + ', window = "address:' + addr(t) + '", follow = false })')
        refresh.restart()
    }
    Timer { id: refresh; interval: 250; onTriggered: Hyprland.refreshToplevels() }

    // dim the desktop
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.45 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Column {
        id: content
        anchors.centerIn: parent
        spacing: 18
        opacity: Math.min(1, spring.value * 1.4)
        scale: 0.92 + 0.08 * spring.value

        // search
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 420; height: 48
            radius: 24
            color: Theme.surfaceContainerHigh
            MaterialIcon { id: sicon; anchors.left: parent.left; anchors.leftMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: Theme.colOnSurfaceVariant }
            TextInput {
                id: search
                anchors.left: sicon.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                color: Theme.colOnSurface
                font.family: Theme.fontFamily; font.pixelSize: 15
                clip: true
                Text { visible: !search.text; text: "Find a window"; color: Theme.colOnSurfaceVariant; font: search.font }
                Keys.onEscapePressed: Ui.close()
                Keys.onReturnPressed: { const t = win.windows.find(w => win.matches(w)); if (t) win.goWindow(t) }
                Keys.onPressed: e => {
                    // Tab / arrows with an empty search: next / previous workspace
                    if (search.text) return
                    if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right) { win.goWorkspace(win.activeWs % win.count + 1); e.accepted = true }
                    else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) { win.goWorkspace((win.activeWs + win.count - 2) % win.count + 1); e.accepted = true }
                }
            }
        }

        Grid {
            id: grid
            columns: win.cols
            spacing: 16
            Repeater {
                model: win.count
                Rectangle {
                    id: cell
                    required property int index
                    readonly property int wsId: index + 1
                    readonly property var wins: win.windows.filter(t => t.lastIpcObject.workspace.id === wsId)
                    readonly property bool dropHere: dragArea.dragging && dragArea.overWs === wsId
                    width: win.cellW; height: win.cellH
                    radius: Theme.r(18)
                    color: Theme.withAlpha(Theme.surfaceContainer, 0.92)
                    border.width: dropHere ? 3 : wsId === win.activeWs ? 2 : 1
                    border.color: dropHere || wsId === win.activeWs ? Theme.primary : Theme.withAlpha(Theme.outlineVariant, 0.6)
                    clip: true

                    MouseArea { anchors.fill: parent; onClicked: win.goWorkspace(cell.wsId) }
                    StyledText {
                        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 10
                        text: cell.wsId
                        font.pixelSize: 22; font.weight: Font.Bold
                        color: cell.wsId === win.activeWs ? Theme.primary : Theme.colOnSurfaceVariant
                        opacity: 0.8
                        z: 5
                    }
                    StyledText {
                        anchors.centerIn: parent
                        visible: cell.wins.length === 0
                        text: "Empty"
                        font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                        opacity: 0.6
                    }

                    Repeater {
                        model: cell.wins
                        Item {
                            id: tile
                            required property var modelData
                            readonly property var o: modelData.lastIpcObject
                            readonly property bool hit: win.matches(modelData)
                            x: ((o.at?.[0] ?? 0) - (win.mon?.x ?? 0)) * win.scaleF
                            y: ((o.at?.[1] ?? 0) - (win.mon?.y ?? 0)) * win.scaleF
                            width: Math.max(24, (o.size?.[0] ?? 100) * win.scaleF)
                            height: Math.max(24, (o.size?.[1] ?? 100) * win.scaleF)
                            z: o.floating ? 2 : 1
                            opacity: hit ? 1 : 0.25

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: Theme.r(10)
                                color: Theme.surfaceContainerHighest
                                border.width: tileMouse.containsMouse || (win.q && tile.hit) ? 2 : 0
                                border.color: Theme.primary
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
                                    entry: ({ icon: (DesktopEntries.heuristicLookup(tile.o.class ?? "")?.icon) ?? (tile.o.class ?? ""), name: tile.o.class ?? "?" })
                                    visible: !shot.hasContent
                                    opacity: 0.9
                                }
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
                                    ghost.source = tile.modelData; ghost.x = p.x; ghost.y = p.y
                                    ghost.width = tile.width; ghost.height = tile.height
                                }
                                onPositionChanged: m => { if (drag.active) { dragArea.dragging = true; dragArea.track(mapToItem(grid, m.x, m.y)) } }
                                onReleased: {
                                    if (dragArea.dragging) {
                                        if (dragArea.overWs > 0 && dragArea.overWs !== tile.o.workspace.id) win.moveTo(tile.modelData, dragArea.overWs)
                                        dragArea.dragging = false
                                        ghost.source = null
                                    }
                                }
                                onClicked: if (!dragArea.dragging) win.goWindow(tile.modelData)
                            }
                        }
                    }
                }
            }
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Click to go · drag a window to another workspace · type to find · Tab next workspace"
            font.pixelSize: 12; color: "white"; opacity: 0.7
        }
    }

    // which workspace the dragged window is over
    QtObject {
        id: dragArea
        property bool dragging: false
        property int overWs: 0
        function track(p) {
            const c = Math.floor(p.x / (win.cellW + grid.spacing)), r = Math.floor(p.y / (win.cellH + grid.spacing))
            const id = r * win.cols + c + 1
            overWs = c >= 0 && c < win.cols && r >= 0 && id <= win.count ? id : 0
        }
    }
    // the window you drag
    Rectangle {
        id: ghost
        property var source: null
        visible: dragArea.dragging
        radius: Theme.r(10)
        color: Theme.withAlpha(Theme.primary, 0.35)
        border.width: 2; border.color: Theme.primary
        z: 100
    }
}
