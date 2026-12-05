import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Empty = small ring, occupied = soft square, active = spinning M3 cookie
// with the number in it. Click to switch, scroll to cycle.
Island {
    id: root
    required property var barScreen
    padding: 6
    spacing: 2

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(barScreen)
    readonly property int activeId: monitor?.activeWorkspace?.id ?? 1
    readonly property var existing: Hyprland.workspaces.values.map(w => w.id)
    readonly property int count: Math.max(Theme.workspaceCount, ...existing.filter(id => id > 0))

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

            ExpressiveShape {
                anchors.centerIn: parent
                width: 24; height: 24
                lobes: 8
                depth: 0.13
                color: Theme.primary
                scale: ws.active ? 1 : 0
                rotation: ws.active ? 45 : 0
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
            Rectangle {
                anchors.centerIn: parent
                visible: !ws.active
                width: ws.occupied ? 8 : 6
                height: width
                radius: ws.occupied ? 2.5 : 3
                color: ws.occupied ? Theme.colOnSurfaceVariant : "transparent"
                border.width: ws.occupied ? 0 : 1.5
                border.color: Theme.outline
                scale: hover.containsMouse ? 1.4 : 1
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
