import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../config"
import "../components"
import "../services"

// Notification panel: just your notifications, dropping from the bell in the
// bar. Silent mode and Clear all at the top; Esc or a click outside closes it.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-notifications"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    Springy {
        id: spring
        open: Ui.panel === "notifs"
        onOpenChanged: if (open) card.forceActiveFocus()
    }

    // click outside closes
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.12 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 24, 420)
        height: Math.min(parent.height - y - 12, col.implicitHeight + list.contentHeight + 28)
        x: Theme.barPosition === "left" ? Theme.edgeInset("left") : parent.width - width - Theme.edgeInset("right")
        y: Theme.barPosition === "bottom" ? parent.height - height - Theme.edgeInset("bottom") : Theme.edgeInset("top")
        transformOrigin: Theme.barPosition === "bottom" ? Item.Bottom : Item.Top
        scale: 0.9 + 0.1 * spring.value
        opacity: Math.min(1, spring.value * 1.4)
        radius: Theme.radiusXL
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true
        Keys.onEscapePressed: Ui.close()
        Behavior on height { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        Column {
            id: col
            x: 16; y: 14
            width: parent.width - 32
            spacing: 10

            // header
            Item {
                width: parent.width
                height: 40
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "Notifications"; font.pixelSize: 18; font.weight: Font.DemiBold }
                    StyledText {
                        text: Notifs.count === 0 ? "Nothing new" : Notifs.count + (Notifs.count === 1 ? " notification" : " notifications")
                        font.pixelSize: 12; font.weight: Font.Normal
                        color: Theme.colOnSurfaceVariant
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Chip {
                        size: 34
                        icon: Notifs.dnd ? "notifications_off" : "notifications_active"
                        text: "Silent"
                        selected: Notifs.dnd
                        onClicked: Notifs.setDnd(!Notifs.dnd)
                    }
                    Chip {
                        visible: Notifs.count > 0
                        size: 34
                        icon: "clear_all"
                        text: "Clear all"
                        onClicked: Notifs.clearAll()
                    }
                }
            }

            // empty state
            Column {
                visible: Notifs.count === 0
                width: parent.width
                topPadding: 18
                bottomPadding: 18
                spacing: 8
                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Notifs.dnd ? "notifications_off" : "notifications_none"
                    size: 40
                    color: Theme.outline
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Notifs.dnd ? "Silent mode is on. New ones still land here." : "You're all caught up"
                    color: Theme.colOnSurfaceVariant
                    font.weight: Font.Normal
                }
            }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: col.bottom; bottom: parent.bottom; margins: 10; topMargin: 6 }
            visible: Notifs.count > 0
            clip: true
            spacing: 6
            model: Notifs.list.slice().reverse()       // newest first
            boundsBehavior: Flickable.StopAtBounds
            delegate: NotifCard {
                required property var modelData
                notif: modelData
                width: ListView.view.width
            }
            add: Transition { NumberAnimation { property: "x"; from: 60; duration: Theme.dur(400); easing.type: Easing.OutBack } }
            removeDisplaced: Transition { NumberAnimation { property: "y"; duration: Theme.dur(250); easing.type: Easing.OutCubic } }
        }
    }
}
