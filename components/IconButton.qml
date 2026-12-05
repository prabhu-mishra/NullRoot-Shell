import QtQuick
import "../config"

// Round M3 icon button (standard / tonal / filled).
Rectangle {
    id: root
    property string icon: ""
    property string style: "standard"     // standard | tonal | filled
    property int size: 40
    property bool enabled_: true
    signal clicked()

    implicitWidth: size
    implicitHeight: size
    radius: mouse.pressed ? size * 0.3 : size / 2       // expressive press morph
    Behavior on radius { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutBack } }
    color: style === "filled" ? Theme.primary
         : style === "tonal" ? Theme.secondaryContainer : "transparent"
    opacity: enabled_ ? 1 : 0.38

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.style === "filled" ? Theme.colOnPrimary : Theme.colOnSurface
        opacity: mouse.pressed ? Theme.pressOpacity : mouse.containsMouse ? Theme.hoverOpacity : 0
    }
    MaterialIcon {
        anchors.centerIn: parent
        text: root.icon
        fill: 1
        size: Math.round(root.size * 0.5)
        color: root.style === "filled" ? Theme.colOnPrimary
             : root.style === "tonal" ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled_
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
