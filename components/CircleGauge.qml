import QtQuick
import QtQuick.Shapes
import "../config"

// M3 circular progress indicator with an icon in the middle.
Item {
    id: root
    property real value: 0
    property string icon: ""
    property string label: ""
    property color accent: Theme.primary
    property real shown: value
    Behavior on shown { NumberAnimation { duration: Theme.dur(700); easing.type: Easing.OutCubic } }

    implicitWidth: 72
    implicitHeight: 96

    Item {
        id: ring
        width: 60; height: 60
        anchors.horizontalCenter: parent.horizontalCenter

        WavyCircle {
            anchors.fill: parent
            thickness: 6; amplitude: 1.5
            color: root.accent
            value: root.shown
        }
        MaterialIcon {
            anchors.centerIn: parent
            text: root.icon
            fill: 1
            size: 22
            color: root.accent
        }
    }
    Column {
        anchors { top: ring.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(root.value * 100) + "%"
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            font.pixelSize: 11
            font.weight: Font.Normal
            color: Theme.colOnSurfaceVariant
        }
    }
}
