import QtQuick
import "../config"
import "../services"

// A bar island: a floating pill in "islands" style, flat in "strip" style.
// Children go into a centred Row.
Rectangle {
    id: root
    default property alias content: row.data
    property alias spacing: row.spacing
    property int padding: 10
    property bool interactive: false
    property alias hovered: mouse.containsMouse
    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitHeight: Theme.islandHeight
    implicitWidth: row.implicitWidth + padding * 2
    radius: height / 2
    color: Settings.islands ? Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity) : "transparent"
    border.width: Settings.islands ? 1 : 0
    border.color: Theme.withAlpha(Theme.outlineVariant, 0.5)

    Behavior on implicitWidth { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 1.3 } }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.colOnSurface
        opacity: !root.interactive ? 0 : mouse.pressed ? Theme.pressOpacity : mouse.containsMouse ? Theme.hoverOpacity : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: m => root.clicked(m)
        onWheel: w => root.wheel(w)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
    }
}
