import QtQuick
import "../config"

// M3 container chip with a hover/press state layer.
// Children go into a centered RowLayout-like Row.
Rectangle {
    id: root
    default property alias content: row.data
    property alias rowSpacing: row.spacing
    property int padding: 12
    property color stateColor: Theme.colOnSurface
    property bool interactive: false
    property alias hovered: mouse.containsMouse
    property alias pressed: mouse.pressed

    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + padding * 2
    radius: Theme.radiusFull
    color: Theme.surfaceContainerHigh

    Behavior on implicitWidth { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
    Behavior on color { ColorAnimation { duration: Theme.durShort } }

    // State layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.stateColor
        opacity: !root.interactive ? 0
               : mouse.pressed ? Theme.pressOpacity
               : mouse.containsMouse ? Theme.hoverOpacity : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: m => root.clicked(m)
        onWheel: w => root.wheel(w)
    }
}
