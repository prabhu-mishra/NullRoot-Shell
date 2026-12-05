import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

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

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => Hypr.focusWorkspace(e.angleDelta.y > 0 ? "e-1" : "e+1")
    }
}
