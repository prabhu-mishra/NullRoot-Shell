import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"
import Quickshell.Widgets

Page {
    id: page
    title: "Wallpaper"
    sub: "Pictures from ~/Pictures/Wallpapers. The colours of the whole desktop follow the one you pick."

    Row {
        spacing: 8
        Chip { icon: "shuffle"; text: "Random"; filled: true; onClicked: Wallpapers.random() }
        Chip { icon: "view_carousel"; text: "Open the wallpaper dock"; onClicked: { Ui.settingsOpen = false; Ui.open("wallpaper") } }
        Chip { icon: "folder_open"; text: "Open folder"; onClicked: Quickshell.execDetached(["xdg-open", Wallpapers.directory]) }
    }

    Grid {
        id: grid
        width: parent.width
        columns: Math.max(2, Math.floor((width + 12) / 212))
        spacing: 12
        readonly property real cellW: (width - (columns - 1) * spacing) / columns
        Repeater {
            model: Wallpapers.model
            Item {
                id: cell
                required property string filePath
                required property string fileName
                readonly property bool cur: filePath === Wallpapers.current
                width: grid.cellW
                height: width * 9 / 16
                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: cell.cur ? 4 : 0
                    radius: cell.cur ? Theme.r(14) : Theme.r(18)
                    color: Theme.surfaceContainerHigh
                    Behavior on anchors.margins { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack } }
                    Image {
                        anchors.fill: parent
                        source: { Wallpapers.framesTick; return "file://" + Wallpapers.stillOf(cell.filePath) }
                        sourceSize.width: 320
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        scale: ma.containsMouse ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.r(18)
                    color: "transparent"
                    border.width: cell.cur ? 3 : 0
                    border.color: Theme.primary
                }
                Rectangle {
                    visible: cell.cur
                    anchors { right: parent.right; bottom: parent.bottom; margins: 10 }
                    width: 28; height: 28; radius: 14
                    color: Theme.primary
                    MaterialIcon { anchors.centerIn: parent; text: "check"; size: 18; fill: 1; color: Theme.colOnPrimary }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Wallpapers.set(cell.filePath) }
            }
        }
    }
    StyledText {
        visible: Wallpapers.model.count === 0
        text: "No pictures yet. Put some in " + Wallpapers.directory
        color: Theme.colOnSurfaceVariant
    }
}
