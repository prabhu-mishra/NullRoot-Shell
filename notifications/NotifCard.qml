import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../config"
import "../components"
import "../services"

// One notification. Used for popups and in the control centre history.
Rectangle {
    id: root
    required property var notif
    property bool popup: false
    signal hide()

    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property string iconSrc: {
        const i = notif?.appIcon ?? ""
        if (i === "") return ""
        if (i.startsWith("/")) return "file://" + i
        if (i.startsWith("file:") || i.startsWith("image:")) return i
        return Quickshell.iconPath(i, true)
    }
    readonly property var actions: (notif?.actions ?? []).filter(a => a.identifier !== "default")

    implicitHeight: content.implicitHeight + 24
    radius: Theme.r(20)
    color: critical ? Theme.errorContainer : popup ? Theme.surfaceContainerHigh : Theme.surfaceContainer
    border.width: popup ? 1 : 0
    border.color: Theme.withAlpha(Theme.outlineVariant, 0.6)

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const def = (root.notif?.actions ?? []).find(a => a.identifier === "default")
            if (def) def.invoke()
            if (root.popup) root.hide(); else root.notif?.dismiss()
        }
    }

    Row {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 12

        // Image / app icon / fallback
        Item {
            width: 40; height: 40
            ClippingRectangle {
                anchors.fill: parent
                radius: Theme.r(12)
                visible: (root.notif?.image ?? "") !== ""
                color: "transparent"
                Image { anchors.fill: parent; source: root.notif?.image ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            IconImage {
                anchors.fill: parent
                visible: (root.notif?.image ?? "") === "" && root.iconSrc !== ""
                source: root.iconSrc
                implicitSize: 40
            }
            Rectangle {
                anchors.fill: parent
                visible: (root.notif?.image ?? "") === "" && root.iconSrc === ""
                radius: Theme.r(20)
                color: Theme.primaryContainer
                MaterialIcon { anchors.centerIn: parent; text: "notifications"; fill: 1; color: Theme.colOnPrimaryContainer }
            }
        }

        Column {
            width: parent.width - 52 - 28
            spacing: 2

            StyledText {
                width: parent.width
                text: (root.notif?.appName || "Notification") + "  ·  " + Notifs.ago(root.notif)
                font.pixelSize: 11
                font.weight: Font.Normal
                color: root.critical ? Theme.colOnErrorContainer : Theme.colOnSurfaceVariant
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                text: root.notif?.summary ?? ""
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: root.critical ? Theme.colOnErrorContainer : Theme.colOnSurface
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                visible: text !== ""
                text: root.notif?.body ?? ""
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: root.popup ? 4 : 2
                elide: Text.ElideRight
                font.pixelSize: 13
                font.weight: Font.Normal
                color: root.critical ? Theme.colOnErrorContainer : Theme.colOnSurfaceVariant
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            // Actions: M3 tonal buttons
            Flow {
                width: parent.width
                visible: root.actions.length > 0
                spacing: 6
                topPadding: 6
                Repeater {
                    model: root.actions
                    Rectangle {
                        required property var modelData
                        height: 32
                        width: actionLabel.implicitWidth + 28
                        radius: Theme.r(16)
                        color: Theme.secondaryContainer
                        StyledText {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            color: Theme.colOnSecondaryContainer
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { parent.modelData.invoke(); if (root.popup) root.hide() }
                        }
                    }
                }
            }
        }
    }

    IconButton {
        anchors { top: parent.top; right: parent.right; margins: 6 }
        size: 28
        icon: "close"
        onClicked: root.notif?.dismiss()
    }
}
