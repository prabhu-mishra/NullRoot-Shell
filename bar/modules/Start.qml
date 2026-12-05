import QtQuick
import "../../config"
import "../../components"
import "../../services"

// Start button: opens the launcher.
Island {
    interactive: true
    padding: 6
    onClicked: Ui.toggle("launcher")
    Rectangle {
        width: 22; height: 22
        radius: Theme.barR(Ui.panel === "launcher" ? 7 : 11)
        color: Theme.primary
        Behavior on radius { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack } }
        MaterialIcon { anchors.centerIn: parent; text: "grid_view"; fill: 1; size: 14; color: Theme.colOnPrimary }
    }
}
