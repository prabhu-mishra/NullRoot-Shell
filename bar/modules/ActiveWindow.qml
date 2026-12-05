import QtQuick
import Quickshell.Hyprland
import "../../config"
import "../../components"

Island {
    id: root
    readonly property var win: Hyprland.activeToplevel
    readonly property bool isOnActiveWs: win?.workspace?.id === Hyprland.focusedMonitor?.activeWorkspace?.id
    readonly property string title: isOnActiveWs ? (win?.title ?? "") : ""
    visible: title.length > 0

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        width: Math.min(implicitWidth, 260)
        elide: Text.ElideRight
        font.pixelSize: 12
        color: Theme.colOnSurfaceVariant
    }
}
