import QtQuick
import "../../config"
import "../../components"

// Split quick-settings tile: the body toggles, the chevron opens its page.
Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string sub: ""
    property bool active: false
    signal clicked()
    signal expand()

    implicitHeight: 68
    radius: active ? height / 2 : Theme.r(22)
    color: active ? Theme.primary : Theme.surfaceContainerHigh
    scale: body.pressed || more.pressed ? 0.96 : 1
    Behavior on radius { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
    Behavior on scale { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack; easing.overshoot: 2 } }
    readonly property color fg: active ? Theme.colOnPrimary : Theme.colOnSurface

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.fg
        opacity: body.containsMouse ? Theme.hoverOpacity : 0
    }
    Rectangle {
        id: iconBg
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        width: 48; height: 48; radius: 24
        color: root.active ? Theme.withAlpha(Theme.colOnPrimary, 0.16) : Theme.surfaceContainerHighest
        MaterialIcon { anchors.centerIn: parent; text: root.icon; fill: root.active ? 1 : 0; size: 24; color: root.fg }
    }
    Column {
        anchors { left: iconBg.right; leftMargin: 10; right: moreBtn.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
        StyledText { width: parent.width; text: root.label; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; color: root.fg }
        StyledText { width: parent.width; text: root.sub; visible: text !== ""; font.pixelSize: 12; font.weight: Font.Normal; elide: Text.ElideRight; color: root.fg; opacity: 0.8 }
    }
    MouseArea {
        id: body
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: moreBtn.left }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    Rectangle {
        id: moreBtn
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        width: 36; height: 36; radius: 18
        color: more.containsMouse ? Theme.withAlpha(root.fg, 0.14) : Theme.withAlpha(root.fg, 0.06)
        MaterialIcon { anchors.centerIn: parent; text: "chevron_right"; color: root.fg }
        MouseArea { id: more; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.expand() }
    }
}
