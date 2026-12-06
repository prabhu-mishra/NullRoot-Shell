import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// The control centre's toggles on the desktop (same list and order as
// Settings → Control centre). shapes: expressive shapes that morph when on ·
// tiles: labelled tiles.
Card {
    id: root
    property string style: "shapes"
    padding: 16
    readonly property var ids: QuickToggles.order.slice(0, 8)
    readonly property var shapesOn: ["cookie9", "clover4", "sunny", "flower", "gem", "softburst", "cookie6", "pentagon"]

    Grid {
        columns: 4
        spacing: root.style === "tiles" ? 8 : 12
        Repeater {
            model: root.ids
            Item {
                required property string modelData
                required property int index
                readonly property bool on: QuickToggles.active(modelData)
                width: root.style === "tiles" ? 120 : 60
                height: root.style === "tiles" ? 52 : 78
                // shapes
                Column {
                    visible: root.style === "shapes"
                    spacing: 4
                    Item {
                        width: 60; height: 60
                        M3Shape {
                            anchors.fill: parent
                            shape: parent.parent.parent.on ? root.shapesOn[index % root.shapesOn.length] : "circle"
                            color: parent.parent.parent.on ? Theme.primary : Theme.surfaceContainerHighest
                            rotation: parent.parent.parent.on ? 0 : -45
                            Behavior on rotation { NumberAnimation { duration: 500; easing.type: Easing.OutBack } }
                        }
                        MaterialIcon { anchors.centerIn: parent; text: QuickToggles.icon(modelData); fill: parent.parent.parent.on ? 1 : 0; size: 24
                            color: parent.parent.parent.on ? Theme.colOnPrimary : Theme.colOnSurface }
                    }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; width: 64; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: QuickToggles.label(modelData); font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                }
                // tiles
                Rectangle {
                    visible: root.style === "tiles"
                    anchors.fill: parent
                    radius: parent.on ? Theme.r(18) : Theme.r(26)
                    color: parent.on ? Theme.primary : Theme.surfaceContainerHighest
                    Behavior on radius { NumberAnimation { duration: 250 } }
                    Row {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        MaterialIcon { text: QuickToggles.icon(modelData); fill: parent.parent.parent.on ? 1 : 0; size: 20; color: parent.parent.parent.on ? Theme.colOnPrimary : Theme.colOnSurface }
                        StyledText { width: 70; elide: Text.ElideRight; text: QuickToggles.label(modelData); font.pixelSize: 12; font.weight: Font.DemiBold
                            color: parent.parent.parent.on ? Theme.colOnPrimary : Theme.colOnSurface; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: QuickToggles.run(modelData) }
            }
        }
    }
}
