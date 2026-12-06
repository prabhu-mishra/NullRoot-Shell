import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Red dot + time while recording the screen. Click to stop.
Island {
    visible: Capture.recording
    interactive: true
    padding: 8
    spacing: 6
    onClicked: Capture.stop()
    Rectangle {
        width: 10; height: 10; radius: 5
        color: Theme.errorColor
        SequentialAnimation on opacity { running: Capture.recording; loops: Animation.Infinite; NumberAnimation { to: 0.3; duration: 700 } NumberAnimation { to: 1; duration: 700 } }
    }
    StyledText { visible: !Theme.barVertical; text: Capture.clock(Capture.elapsed); font.pixelSize: 12; font.features: { "tnum": 1 } }
    MaterialIcon { text: "stop"; size: 16; fill: 1; color: Theme.errorColor }
}
