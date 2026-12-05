import QtQuick
import "../../config"
import "../../components"
import "../../services"

Island {
    interactive: true
    padding: 7
    onClicked: Ui.toggle("session")
    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: "power_settings_new"
        fill: 1
        size: 17
        color: Ui.panel === "session" ? Theme.errorColor : Theme.colOnSurfaceVariant
    }
}
