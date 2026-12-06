import QtQuick
import "../../../config"
import "../../../components"

// A titled card of setting rows.
Column {
    id: root
    property string title: ""
    default property alias rows: box.data
    width: parent?.width ?? 600
    spacing: 8

    StyledText {
        visible: root.title !== ""
        leftPadding: 8
        text: root.title
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: Theme.primary
    }
    Rectangle {
        width: parent.width
        height: box.implicitHeight + 8
        radius: Theme.r(24)
        color: Theme.surfaceContainerLow
        Column {
            id: box
            x: 4; y: 4
            width: parent.width - 8
            spacing: 2
        }
    }
}
