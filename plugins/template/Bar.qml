import QtQuick
import qs.config
import qs.components

// Bar part: an island in the top bar (right side, before notifications).
// Click it for a popup; the number in it is saved with plugin.set().
Island {
    id: root
    property var plugin                       // given by NullRoot
    readonly property int count: plugin?.get("count", 0) ?? 0

    interactive: true
    onClicked: pop.open = !pop.open

    MaterialIcon { text: root.plugin?.icon ?? "extension"; color: Theme.primary }
    StyledText { text: (root.plugin?.name ?? "") + " " + root.count }

    // Use BarPopup for anything that opens from the bar: Esc or a click anywhere
    // else closes it, it sits right on every bar style, and the notch stays open
    // while it shows. (Not PopupWindow or HyprlandFocusGrab.)
    BarPopup {
        id: pop
        anchorItem: root
        cardWidth: 260
        cardHeight: body.implicitHeight + 28
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusXL
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
            Column {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 10
                StyledText { text: "Counted to " + root.count; font.pixelSize: 15; font.weight: Font.DemiBold }
                Chip { icon: "add"; text: "Count up"; filled: true; onClicked: root.plugin.set("count", root.count + 1) }
            }
        }
    }
}
