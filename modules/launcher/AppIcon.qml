import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../config"

// Themed app icon; falls back to an M3 monogram when the theme lacks it.
Item {
    id: root
    property var entry
    property int size: 36
    readonly property string path: entry?.icon ? Quickshell.iconPath(entry.icon, true) : ""
    implicitWidth: size; implicitHeight: size

    IconImage {
        anchors.fill: parent
        visible: root.path !== ""
        source: root.path
        implicitSize: root.size
    }
    Rectangle {
        anchors.fill: parent
        visible: root.path === ""
        radius: Theme.radiusMedium
        color: Theme.tertiaryContainer
        Text {
            anchors.centerIn: parent
            text: (root.entry?.name ?? "?").charAt(0).toUpperCase()
            color: Theme.colOnTertiaryContainer
            font.family: Theme.fontFamily
            font.pixelSize: root.size * 0.45
            font.weight: Font.Bold
        }
    }
}
