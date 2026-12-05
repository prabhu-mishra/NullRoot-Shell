import QtQuick
import "../config"
import "../components"

// One network / device in a control-centre page.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string sub: ""
    property bool active: false
    property bool busy: false
    property string trailing: ""          // trailing icon
    default property alias extra: extraCol.data
    signal clicked()
    signal trailingClicked()

    implicitHeight: 56 + extraCol.implicitHeight
    radius: Theme.r(18)
    color: active ? Theme.secondaryContainer : mouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.durShort } }
    readonly property color fg: active ? Theme.colOnSecondaryContainer : Theme.colOnSurface

    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }

    Item {
        id: line
        width: parent.width; height: 56
        Rectangle {
            id: ic
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            width: 40; height: 40; radius: 20
            color: root.active ? Theme.primary : Theme.surfaceContainerHighest
            MaterialIcon { anchors.centerIn: parent; text: root.icon; fill: 1; color: root.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant }
        }
        Column {
            anchors { left: ic.right; leftMargin: 12; right: tail.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            StyledText { width: parent.width; text: root.title; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; color: root.fg }
            StyledText { width: parent.width; text: root.sub; visible: text !== ""; font.pixelSize: 12; font.weight: Font.Normal; elide: Text.ElideRight; color: root.fg; opacity: 0.75 }
        }
        Item {
            id: tail
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            width: root.trailing !== "" || root.busy ? 36 : 0; height: 36
            IconButton {
                anchors.fill: parent
                visible: root.trailing !== "" && !root.busy
                size: 36; icon: root.trailing
                onClicked: root.trailingClicked()
            }
            MaterialIcon {
                anchors.centerIn: parent
                visible: root.busy
                text: "progress_activity"; color: Theme.primary
                RotationAnimation on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
            }
        }
    }
    Column { id: extraCol; anchors { top: line.bottom; left: parent.left; right: parent.right; margins: 10; topMargin: 0 } }
}
