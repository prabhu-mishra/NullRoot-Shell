import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../../config"
import "../../../components"
import "../../../services"

// Bar: shows when updates are waiting. Click for the list and "Update now".
Island {
    id: root
    visible: Config.o.updatesCheck && (Updates.count > 0 || Updates.updating)
    interactive: true
    padding: 8
    spacing: 4
    onClicked: list.visible = !list.visible

    MaterialIcon {
        text: Updates.updating ? "sync" : "system_update_alt"
        size: 17
        color: Updates.shellUpdate ? Theme.tertiary : Theme.primary
        RotationAnimation on rotation { running: Updates.updating; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
    }
    StyledText { visible: !Theme.barVertical || Updates.count < 100; text: Updates.count; font.pixelSize: 12 }

    PopupWindow {
        id: list
        visible: false
        color: "transparent"
        implicitWidth: 340
        implicitHeight: Math.min(480, body.implicitHeight + 24)
        anchor.item: root
        anchor.rect.x: Theme.barPosition === "left" ? root.width + 8 : Theme.barPosition === "right" ? -implicitWidth - 8 : root.width / 2 - implicitWidth / 2
        anchor.rect.y: Theme.barPosition === "top" ? root.height + 10 : Theme.barPosition === "bottom" ? -implicitHeight - 10 : 0
        HyprlandFocusGrab { windows: [list]; active: list.visible; onCleared: list.visible = false }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusXL
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
            Column {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                spacing: 8
                Item {
                    width: parent.width; height: 34
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 4
                        StyledText { text: Updates.count + (Updates.count === 1 ? " update" : " updates"); font.pixelSize: 16; font.weight: Font.DemiBold }
                        StyledText {
                            text: Updates.aurCount ? Updates.aurCount + " from the AUR" : "From the Arch repositories"
                            font.pixelSize: 11; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                        }
                    }
                    IconButton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; size: 34; icon: "refresh"; onClicked: Updates.check() }
                }
                Rectangle {
                    visible: Updates.shellUpdate
                    width: parent.width; height: shellNote.implicitHeight + 16
                    radius: Theme.r(14)
                    color: Theme.tertiaryContainer
                    StyledText {
                        id: shellNote
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        wrapMode: Text.Wrap
                        text: "Includes a new Quickshell build: updating fixes the shell's crash risk. Restart the shell afterwards."
                        font.pixelSize: 12; color: Theme.colOnTertiaryContainer
                    }
                }
                ListView {
                    width: parent.width
                    height: Math.min(contentHeight, 300)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Updates.list
                    delegate: Item {
                        required property var modelData
                        width: ListView.view.width; height: 28
                        StyledText {
                            x: 4; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * 0.45; elide: Text.ElideRight
                            text: modelData.name + (modelData.aur ? "  ·  AUR" : "")
                            font.pixelSize: 12
                        }
                        StyledText {
                            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                            width: parent.width * 0.52; elide: Text.ElideLeft; horizontalAlignment: Text.AlignRight
                            text: modelData.old + "  →  " + modelData.new
                            font.pixelSize: 11; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                        }
                    }
                }
                Chip {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "download"; text: Updates.updating ? "Updating…" : "Update now"; filled: true
                    enabled: !Updates.updating
                    onClicked: { list.visible = false; Updates.update() }
                }
            }
        }
    }
}
