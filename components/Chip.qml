import QtQuick
import "../config"

// M3 chip / button: optional icon + label. `selected` = filter chip on,
// `filled` = filled button. Morphs its corners while pressed.
Rectangle {
    id: root
    property string icon: ""
    property string text: ""
    property bool selected: false
    property bool filled: false
    property int size: 36
    signal clicked()

    readonly property bool strong: selected || filled
    implicitHeight: size
    implicitWidth: row.implicitWidth + (icon ? 28 : 32)
    radius: mouse.pressed ? Theme.r(10) : size / 2
    color: filled ? Theme.primary : selected ? Theme.secondaryContainer : "transparent"
    border.width: strong ? 0 : 1
    border.color: Theme.outlineVariant
    Behavior on radius { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutBack } }
    Behavior on color { ColorAnimation { duration: Theme.durShort } }

    readonly property color fg: filled ? Theme.colOnPrimary
                              : selected ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.fg
        opacity: mouse.pressed ? Theme.pressOpacity : mouse.containsMouse ? Theme.hoverOpacity : 0
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        MaterialIcon {
            visible: root.icon !== "" || root.selected
            anchors.verticalCenter: parent.verticalCenter
            text: root.selected && root.icon === "" ? "check" : root.icon
            size: 18
            fill: root.strong ? 1 : 0
            color: root.fg
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.pixelSize: 13
            color: root.fg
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
