import QtQuick
import "../../config"
import "../../components"
import "../../services"

Island {
    interactive: true
    padding: 7
    spacing: 4
    onClicked: Ui.toggle("cc")

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.dnd ? "notifications_off" : Notifs.count > 0 ? "notifications_unread" : "notifications"
        fill: 1
        size: 18
        color: Notifs.dnd ? Theme.outline : Notifs.count > 0 ? Theme.primary : Theme.colOnSurfaceVariant
    }
    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Notifs.count > 0
        text: Notifs.count > 99 ? "99+" : Notifs.count
        font.pixelSize: 12
        font.weight: Font.Bold
        color: Theme.primary
    }
}
