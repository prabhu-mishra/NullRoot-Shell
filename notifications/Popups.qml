import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../config"
import "../services"

// Notification popups, top-right under the bar. They spring in from the
// right, pause while hovered, and hide on their own (critical ones stay).
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-notifications"
    // Settings → Notifications → Popup position
    readonly property string side: Config.o.popupPosition
    anchors { top: true; right: side === "right"; left: side === "left" }
    margins { top: 8; right: 12; left: 12 }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    implicitWidth: 380
    implicitHeight: Math.max(1, column.implicitHeight)
    color: "transparent"
    visible: Notifs.popups.length > 0 && Ui.panel !== "cc" && !LockState.locked

    Column {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups

            Item {
                id: slot
                required property var modelData
                width: column.width
                height: card.implicitHeight

                NotifCard {
                    id: card
                    notif: slot.modelData
                    popup: true
                    width: parent.width
                    x: win.side === "left" ? -parent.width - 20 : win.side === "center" ? 0 : parent.width + 20
                    y: win.side === "center" ? -height - 20 : 0
                    Component.onCompleted: enter.start()
                    onHide: Notifs.hidePopup(slot.modelData)

                    ParallelAnimation {
                        id: enter
                        NumberAnimation { target: card; property: "x"; to: 0; duration: Theme.springIn; easing.type: Easing.OutBack; easing.overshoot: Theme.springOvershoot }
                        NumberAnimation { target: card; property: "y"; to: 0; duration: Theme.springIn; easing.type: Easing.OutBack; easing.overshoot: Theme.springOvershoot }
                    }
                }

                Timer {
                    interval: {
                        const t = slot.modelData?.expireTimeout ?? 0
                        return t > 0 ? Math.min(t * 1000, 30000) : Config.o.popupTimeout * 1000
                    }
                    running: !card.critical && !hover.hovered
                    onTriggered: Notifs.hidePopup(slot.modelData)
                }
                HoverHandler { id: hover }
            }
        }
    }
}
