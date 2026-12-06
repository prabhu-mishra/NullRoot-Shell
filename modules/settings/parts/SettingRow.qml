import QtQuick
import "../../../config"
import "../../../components"

// One setting: icon, title, description, and a control on the right
// (or below, with `wide`). Set `changed` to show a reset arrow.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string sub: ""
    property bool wide: false            // control goes under the text, full width
    property bool changed: false
    property bool clickable: false
    default property alias control: slot.data
    signal clicked()
    signal reset()

    width: parent?.width ?? 600
    implicitHeight: wide ? texts.height + slot.childrenRect.height + 30 : Math.max(64, texts.height + 24)
    radius: Theme.r(20)
    color: clickable && mouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: root.clickable
        enabled: root.clickable
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    MaterialIcon {
        id: ic
        visible: root.icon !== ""
        x: 16
        y: root.wide ? 18 : (parent.height - height) / 2
        text: root.icon
        size: 22
        color: Theme.colOnSurfaceVariant
    }
    Column {
        id: texts
        x: root.icon !== "" ? 54 : 18
        y: root.wide ? 14 : (parent.height - height) / 2
        width: root.wide ? parent.width - x - 18 : parent.width - x - slot.childrenRect.width - resetBtn.width - 36
        StyledText { width: parent.width; text: root.title; font.pixelSize: 15; font.weight: Font.Medium; elide: Text.ElideRight }
        StyledText {
            width: parent.width
            visible: text !== ""
            text: root.sub
            font.pixelSize: 12; font.weight: Font.Normal
            color: Theme.colOnSurfaceVariant
            wrapMode: Text.Wrap
        }
    }
    IconButton {
        id: resetBtn
        visible: root.changed
        width: visible ? 32 : 0
        size: 32
        icon: "undo"
        anchors { right: root.wide ? parent.right : slot.left; rightMargin: root.wide ? 12 : 6 }
        y: root.wide ? 12 : (parent.height - 32) / 2
        onClicked: root.reset()
    }
    Item {
        id: slot
        x: root.wide ? texts.x : parent.width - width - 16
        y: root.wide ? texts.y + texts.height + 10 : (parent.height - height) / 2
        width: root.wide ? parent.width - texts.x - 18 : childrenRect.width
        height: childrenRect.height
    }
}
