import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../../config"
import "../../../components"
import "../../../services"

// Every workspace has its own M3 Expressive shape (shuffled each start):
// empty = a faint small one, occupied = a solid small one, active = big,
// in the primary colour, with the number. Click to switch, scroll to cycle.
Island {
    id: root
    required property var barScreen
    padding: 6
    spacing: 2

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(barScreen)
    readonly property int activeId: monitor?.activeWorkspace?.id ?? 1
    readonly property var existing: Hyprland.workspaces.values.map(w => w.id)
    // Settings → Bar: with more than one screen, show only this screen's workspaces
    readonly property bool perMonitor: Config.o.wsPerMonitor && Hyprland.monitors.values.length > 1
    readonly property var elsewhere: perMonitor ? Hyprland.workspaces.values.filter(w => w.monitor && w.monitor.name !== monitor?.name).map(w => w.id) : []
    readonly property int count: Math.max(Theme.workspaceCount, ...existing.filter(id => id > 0))

    // a random shape per workspace, fresh each start
    readonly property var pool: ["cookie9", "clover4", "sunny", "pentagon", "softburst", "flower", "pill", "cookie4",
                                 "gem", "clover8", "triangle", "cookie6", "hexagon", "oval", "diamond", "cookie12"]
    property var shapes: []
    Component.onCompleted: {
        const a = pool.slice()
        for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]] }
        shapes = a
    }
    function shapeFor(id) { return shapes.length ? shapes[(id - 1) % shapes.length] : "cookie9" }

    Repeater {
        model: root.count

        Item {
            id: ws
            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: wsId === root.activeId
            readonly property bool occupied: root.existing.includes(wsId)
            visible: !root.elsewhere.includes(wsId)
            width: Theme.barVertical ? 24 : (active ? 24 : 15)
            height: Theme.barVertical ? (active ? 24 : 15) : 24
            Behavior on width { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            Behavior on height { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

            // active: big shape with the number
            M3Shape {
                anchors.centerIn: parent
                width: 24; height: 24
                shape: root.shapeFor(ws.wsId)
                color: Theme.primary
                scale: ws.active ? 1 : 0
                rotation: ws.active ? 0 : -90
                Behavior on scale { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 2 } }
                Behavior on rotation { NumberAnimation { duration: Theme.dur(700); easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    rotation: -parent.rotation
                    text: ws.wsId
                    color: Theme.colOnPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
            // others: the same shape, small
            M3Shape {
                anchors.centerIn: parent
                visible: !ws.active
                width: ws.occupied ? 11 : 9
                height: width
                shape: root.shapeFor(ws.wsId)
                color: ws.occupied ? Theme.colOnSurfaceVariant : Theme.withAlpha(Theme.outline, 0.55)
                scale: hover.containsMouse ? 1.35 : 1
                Behavior on scale { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutBack } }
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hypr.focusWorkspace(ws.wsId)
            }
        }
    }

    // this workspace's layout: tiling / scrolling / floating (click to change)
    Item {
        width: 26; height: 26
        Rectangle {
            anchors.centerIn: parent
            width: 22; height: 22; radius: 11
            color: layMouse.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
        }
        MaterialIcon {
            id: layIcon
            anchors.centerIn: parent
            text: Layouts.icons[Layouts.currentMode] ?? "dashboard"
            size: 15
            fill: 1
            color: Theme.colOnSurfaceVariant
            // a little spin when it changes
            onTextChanged: spin.restart()
            RotationAnimation on rotation { id: spin; running: false; from: -90; to: 0; duration: Theme.dur(420); easing.type: Easing.OutBack }
        }
        MouseArea {
            id: layMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => Layouts.cycle(m.button === Qt.RightButton ? -1 : 1)
        }
    }

    // minimized windows: click to list and bring one back
    Item {
        visible: Wins.minimized.length > 0
        width: visible ? minRow.implicitWidth + 12 : 0; height: 26
        Rectangle {
            anchors.fill: parent
            radius: 13
            color: minMouse.containsMouse || minPop.visible ? Theme.secondaryContainer : Theme.withAlpha(Theme.colOnSurface, 0.06)
        }
        Row {
            id: minRow
            anchors.centerIn: parent
            spacing: 3
            MaterialIcon { text: "minimize"; size: 14; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
            StyledText { text: Wins.minimized.length; font.pixelSize: 11; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea {
            id: minMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: m => { if (m.button === Qt.MiddleButton) Wins.restoreLast(); else minPop.visible = !minPop.visible }
        }
        PopupWindow {
            id: minPop
            anchor.item: parent
            anchor.rect.y: Theme.barPosition === "bottom" ? -implicitHeight - 8 : parent.height + 10
            implicitWidth: 300
            implicitHeight: minCol.implicitHeight + 16
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                radius: Theme.r(20)
                color: Theme.surfaceContainerHigh
                border.width: 1
                border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
                Column {
                    id: minCol
                    x: 8; y: 8
                    width: parent.width - 16
                    StyledText { text: "Minimized"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.primary; leftPadding: 8; bottomPadding: 4 }
                    Repeater {
                        model: Wins.minimized
                        Rectangle {
                            required property var modelData
                            width: minCol.width; height: 40
                            radius: Theme.r(14)
                            color: itemMouse.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                            StyledText {
                                x: 10; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 20
                                text: modelData.title || modelData.lastIpcObject?.class || "Window"
                                elide: Text.ElideRight
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: itemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { Wins.restore(modelData); if (Wins.minimized.length <= 1) minPop.visible = false }
                            }
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => Hypr.focusWorkspace(e.angleDelta.y > 0 ? "e-1" : "e+1")
    }
}
