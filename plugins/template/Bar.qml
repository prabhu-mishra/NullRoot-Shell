import QtQuick
import qs.config
import qs.components

// Bar part: an island in the top bar (right side, before notifications).
// Click it to count up; the number is saved with plugin.set().
Island {
    id: root
    property var plugin                       // given by NullRoot
    readonly property int count: plugin?.get("count", 0) ?? 0

    interactive: true
    onClicked: plugin.set("count", count + 1)

    MaterialIcon { text: root.plugin?.icon ?? "extension"; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
    StyledText { text: (root.plugin?.name ?? "") + " " + root.count; anchors.verticalCenter: parent.verticalCenter }
}
