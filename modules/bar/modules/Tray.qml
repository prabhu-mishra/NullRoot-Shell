import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../../../config"
import "../../../components"

Island {
    id: root
    required property var barWindow
    readonly property bool hasItems: SystemTray.items.values.length > 0
    padding: 6
    spacing: 2

    Repeater {
        model: SystemTray.items

        MouseArea {
            id: item
            required property SystemTrayItem modelData
            width: 24; height: 24
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => {
                if (m.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate()
                else if (m.button === Qt.MiddleButton) modelData.secondaryActivate()
                else if (modelData.hasMenu) {
                    const pos = Theme.barPosition
                    const p = pos === "bottom" ? item.mapToItem(null, 0, -6)
                            : pos === "left" ? item.mapToItem(null, item.width + 6, 0)
                            : pos === "right" ? item.mapToItem(null, -6, 0)
                            : item.mapToItem(null, 0, item.height + 6)
                    modelData.display(root.barWindow, p.x, p.y)
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: Theme.barR(12)
                color: Theme.colOnSurface
                opacity: item.containsMouse ? Theme.hoverOpacity : 0
            }
            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: item.modelData.icon
            }
        }
    }
}
