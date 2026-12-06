import QtQuick
import "../../../config"
import "../../../components"

// Scrolling settings page with a big title.
Flickable {
    id: root
    property string title: ""
    property string sub: ""
    default property alias content: col.data
    contentHeight: col.implicitHeight + 48
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: col
        // readable width, centred when the window is wide; full width when it's narrow
        width: Math.min(root.width - (root.width < 700 ? 40 : 56), 960)
        x: Math.max(root.width < 700 ? 20 : 28, (root.width - width) / 2)
        y: 24
        spacing: 20
        Column {
            width: parent.width
            spacing: 4
            StyledText { text: root.title; font.pixelSize: 30; font.weight: Font.Bold }
            StyledText {
                visible: text !== ""
                width: parent.width
                text: root.sub
                wrapMode: Text.Wrap
                font.pixelSize: 14; font.weight: Font.Normal
                color: Theme.colOnSurfaceVariant
            }
        }
    }

    // scroll bar
    Rectangle {
        visible: root.contentHeight > root.height
        x: root.width - 8
        y: root.contentY + root.visibleArea.yPosition * root.height + 4
        width: 4; radius: 2
        height: Math.max(30, root.visibleArea.heightRatio * root.height - 8)
        color: Theme.outlineVariant
        opacity: root.moving ? 1 : 0.5
    }
}
