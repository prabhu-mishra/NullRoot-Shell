import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../../config"
import "../../components"
import "../../services"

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
    readonly property var smart: Notifs.smart(notif)
    property bool snoozeOpen: false
    property bool replyOpen: false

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
            width: parent.width - 52 - 56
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

            // Actions: the app's own, then ones that fit the content
            Flow {
                width: parent.width
                visible: root.actions.length > 0 || root.smart.length > 0 || (root.notif?.hasInlineReply ?? false)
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
                Repeater {
                    model: root.smart
                    Chip {
                        required property var modelData
                        size: 32
                        icon: modelData.icon
                        text: modelData.label
                        onClicked: { Notifs.runSmart(modelData); text = modelData.kind === "copy" ? "Copied" : text }
                    }
                }
                Chip {
                    visible: root.notif?.hasInlineReply ?? false
                    size: 32; icon: "reply"; text: root.notif?.inlineReplyPlaceholder || "Reply"
                    onClicked: { root.replyOpen = true; replyBox.forceActiveFocus() }
                }
            }
            // inline reply
            TextBox {
                id: replyBox
                visible: root.replyOpen
                width: parent.width
                implicitHeight: 38
                placeholderText: "Reply…"
                onAccepted: { if (text.trim()) root.notif?.sendInlineReply(text.trim()); text = ""; root.replyOpen = false; if (root.popup) root.hide() }
                Keys.onEscapePressed: root.replyOpen = false
            }
            // snooze this app
            Flow {
                visible: root.snoozeOpen
                width: parent.width
                spacing: 6
                topPadding: 6
                StyledText { text: "Quiet " + (root.notif?.appName || "this app") + ":"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; height: 30; verticalAlignment: Text.AlignVCenter }
                Repeater {
                    model: [{ t: "30 min", v: 30 }, { t: "1 hour", v: 60 }, { t: "4 hours", v: 240 }, { t: "Until tomorrow", v: "tomorrow" }]
                    Chip {
                        required property var modelData
                        size: 30; text: modelData.t
                        onClicked: { Notifs.snooze(root.notif?.appName, modelData.v); root.snoozeOpen = false; if (root.popup) root.hide() }
                    }
                }
            }
        }
    }

    Row {
        anchors { top: parent.top; right: parent.right; margins: 6 }
        IconButton {
            visible: hoverArea.containsMouse || root.snoozeOpen
            size: 28
            icon: "snooze"
            onClicked: root.snoozeOpen = !root.snoozeOpen
        }
        IconButton {
            size: 28
            icon: "close"
            onClicked: root.notif?.dismiss()
        }
    }
}
