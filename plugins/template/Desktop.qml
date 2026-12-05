import QtQuick
import qs.config
import qs.components

// Desktop part: add it from desktop edit mode (right-click the desktop →
// Edit widgets). NullRoot handles dragging and remembers where it is.
Rectangle {
    id: root
    property var plugin                       // given by NullRoot

    implicitWidth: 240
    implicitHeight: 120
    radius: Theme.radiusXL
    color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity)

    Column {
        anchors.centerIn: parent
        spacing: 6
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: root.plugin?.icon ?? "extension"; size: 32; color: Theme.primary }
        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: root.plugin?.get("message", "Hello from " + (root.plugin?.name ?? "")) ?? "" }
    }
}
