import QtQuick
import "../../config"
import "../../components"

// Quick-settings tile. "On" tiles fill with primary and morph to a pill.
Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string sub: ""
    property bool active: false
    signal clicked()

    implicitHeight: 64
    radius: active ? height / 2 : 20
    color: active ? Theme.primary : Theme.surfaceContainerHigh
    scale: mouse.pressed ? 0.95 : 1
    Behavior on radius { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
    Behavior on scale { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack; easing.overshoot: 2 } }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.active ? Theme.colOnPrimary : Theme.colOnSurface
        opacity: mouse.containsMouse ? Theme.hoverOpacity : 0
    }

    Row {
        anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 12
        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            fill: root.active ? 1 : 0
            size: 22
            color: root.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 34
            StyledText {
                width: parent.width
                text: root.label
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                color: root.active ? Theme.colOnPrimary : Theme.colOnSurface
            }
            StyledText {
                width: parent.width
                visible: text !== ""
                text: root.sub
                font.pixelSize: 12
                font.weight: Font.Normal
                elide: Text.ElideRight
                color: root.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
                opacity: 0.85
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
