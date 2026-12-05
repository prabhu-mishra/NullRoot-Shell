import QtQuick
import "../config"

// M3 switch: the handle grows when on and shows a check.
Rectangle {
    id: root
    property bool checked: false
    signal toggled(bool on)

    implicitWidth: 52
    implicitHeight: 32
    radius: 16
    color: checked ? Theme.primary : Theme.surfaceContainerHighest
    border.width: checked ? 0 : 2
    border.color: Theme.outline
    Behavior on color { ColorAnimation { duration: Theme.durShort } }

    Rectangle {
        id: handle
        width: mouse.pressed ? 28 : root.checked ? 24 : 16
        height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 4 : (mouse.pressed ? 2 : 8)
        color: root.checked ? Theme.colOnPrimary : Theme.outline
        Behavior on x { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
        Behavior on width { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutBack } }
        MaterialIcon {
            anchors.centerIn: parent
            visible: root.checked
            text: "check"; size: 16; fill: 1
            color: Theme.primary
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
