import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"

// Date + time pill. Click opens the control centre.
Island {
    padding: 4
    spacing: 6
    interactive: true
    onClicked: Ui.toggle("cc")

    SystemClock { id: clock; precision: Config.o.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Config.o.clockDate
        leftPadding: 6
        text: Qt.formatDate(clock.date, "ddd d MMM")
        font.pixelSize: 12
        color: Theme.colOnSurfaceVariant
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        height: 24
        width: time.implicitWidth + 20
        radius: Theme.r(12)
        color: Theme.primaryContainer
        StyledText {
            id: time
            anchors.centerIn: parent
            text: Qt.formatTime(clock.date, (Config.o.clock24h ? "hh:mm" : "h:mm")
                                + (Config.o.clockSeconds ? ":ss" : "") + (Config.o.clock24h ? "" : " AP"))
            font.pixelSize: 13
            font.weight: Font.Bold
            color: Theme.colOnPrimaryContainer
        }
    }
}
