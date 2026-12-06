import QtQuick
import "../../config"
import "../../components"

// Small quick toggle: a circle when off, a soft square in primary when on.
Item {
    id: root
    property string icon: ""
    property string label: ""
    property bool active: false
    signal clicked()

    implicitWidth: 68
    implicitHeight: 78

    Rectangle {
        id: btn
        anchors.horizontalCenter: parent.horizontalCenter
        width: 56; height: 56
        radius: root.active ? Theme.r(18) : 28
        color: root.active ? Theme.primary : Theme.surfaceContainerHigh
        scale: mouse.pressed ? 0.9 : 1
        Behavior on radius { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.8 } }
        Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
        Behavior on scale { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack; easing.overshoot: 2 } }
        Rectangle {
            anchors.fill: parent; radius: parent.radius
            color: root.active ? Theme.colOnPrimary : Theme.colOnSurface
            opacity: mouse.containsMouse ? Theme.hoverOpacity : 0
        }
        MaterialIcon {
            anchors.centerIn: parent
            text: root.icon; size: 24
            fill: root.active ? 1 : 0
            color: root.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
        }
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
    }
    StyledText {
        anchors { top: btn.bottom; topMargin: 5; horizontalCenter: parent.horizontalCenter }
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        font.pixelSize: 11
        font.weight: Font.Normal
        elide: Text.ElideRight
        color: Theme.colOnSurfaceVariant
    }
}
