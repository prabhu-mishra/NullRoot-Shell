import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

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

    // one stack per app: newest on top, the rest peek out behind it;
    // hover a stack to fan it out
    readonly property var groups: {
        const out = [], by = {}
        for (const n of Notifs.popups) {
            const a = n.appName || "Other"
            if (!by[a]) { by[a] = { app: a, items: [] }; out.push(by[a]) }
            by[a].items.push(n)
        }
        return out
    }

    Column {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: win.groups

            Item {
                id: group
                required property var modelData
                readonly property var items: modelData.items
                readonly property bool open: hover.hovered && items.length > 1
                width: column.width
                height: open ? fan.implicitHeight : front.height + Math.min(2, items.length - 1) * 9

                Behavior on height { NumberAnimation { duration: Theme.dur(280); easing.type: Easing.OutCubic } }

                // cards peeking out behind the top one
                Repeater {
                    model: group.open ? 0 : Math.min(2, group.items.length - 1)
                    Rectangle {
                        required property int index
                        x: (index + 1) * 10; width: group.width - (index + 1) * 20
                        y: front.y + (index + 1) * 9
                        height: front.height
                        radius: Theme.r(20)
                        color: index === 0 ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: Theme.withAlpha(Theme.outlineVariant, 0.8)
                        opacity: 1 - index * 0.3
                    }
                }

                NotifCard {
                    id: front
                    visible: !group.open
                    notif: group.items[0]
                    popup: true
                    width: parent.width
                    x: win.side === "left" ? -parent.width - 20 : win.side === "center" ? 0 : parent.width + 20
                    y: win.side === "center" ? -height - 20 : 0
                    Component.onCompleted: enter.start()
                    onHide: Notifs.hidePopup(group.items[0])
                    ParallelAnimation {
                        id: enter
                        NumberAnimation { target: front; property: "x"; to: 0; duration: Theme.springIn; easing.type: Easing.OutBack; easing.overshoot: Theme.springOvershoot }
                        NumberAnimation { target: front; property: "y"; to: 0; duration: Theme.springIn; easing.type: Easing.OutBack; easing.overshoot: Theme.springOvershoot }
                    }
                    // "+3" badge
                    Rectangle {
                        visible: group.items.length > 1
                        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 16; bottomMargin: -10 }
                        height: 20; width: badge.implicitWidth + 14; radius: 10
                        color: Theme.primary
                        StyledText { id: badge; anchors.centerIn: parent; text: "+" + (group.items.length - 1) + " more"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.colOnPrimary }
                    }
                }

                // fanned out
                Column {
                    id: fan
                    visible: group.open
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: group.open ? group.items : []
                        NotifCard {
                            required property var modelData
                            notif: modelData
                            popup: true
                            width: fan.width
                            onHide: Notifs.hidePopup(modelData)
                        }
                    }
                }

                onItemsChanged: hideTimer.restart()
                Timer {
                    id: hideTimer
                    interval: {
                        const t = group.items[0]?.expireTimeout ?? 0
                        return t > 0 ? Math.min(t * 1000, 30000) : Config.o.popupTimeout * 1000
                    }
                    running: !front.critical && !hover.hovered
                    onTriggered: { for (const n of group.items.slice()) Notifs.hidePopup(n) }
                }
                HoverHandler { id: hover }
            }
        }
    }
}
