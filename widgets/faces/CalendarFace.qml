import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"

// This month, today on a primary circle. Scroll to page through months.
Card {
    id: root
    padding: 16
    property int offset: 0
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date today: clock.date
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int firstDay: Fmt.offset(shown)          // Settings → Language & region
    readonly property int days: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()

    Column {
        spacing: 6
        Item {
            width: grid.width; height: 30
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 4
                text: Qt.formatDate(root.shown, "MMMM yyyy")
                font.pixelSize: 15; font.weight: Font.DemiBold
                color: Theme.primary
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                IconButton { size: 28; icon: "chevron_left"; onClicked: root.offset-- }
                IconButton { size: 28; icon: "chevron_right"; onClicked: root.offset++ }
            }
        }
        Grid {
            id: grid
            columns: 7
            Repeater {
                model: Fmt.dayLetters
                StyledText {
                    required property string modelData
                    width: 30; height: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.pixelSize: 11
                    color: Theme.colOnSurfaceVariant
                }
            }
            Repeater {
                model: 42
                Item {
                    required property int index
                    readonly property int day: index - root.firstDay + 1
                    readonly property bool valid: day >= 1 && day <= root.days
                    readonly property bool isToday: valid && root.offset === 0 && day === root.today.getDate()
                    width: 30; height: 28
                    visible: index < 35 || root.firstDay + root.days > 35
                    Rectangle {
                        anchors.centerIn: parent
                        width: 26; height: 26; radius: 13
                        color: parent.isToday ? Theme.primary : "transparent"
                    }
                    StyledText {
                        anchors.centerIn: parent
                        visible: parent.valid
                        text: parent.day
                        font.pixelSize: 12
                        font.weight: parent.isToday ? Font.Bold : Font.Normal
                        color: parent.isToday ? Theme.colOnPrimary
                             : index % 7 > 4 ? Theme.tertiary : Theme.colOnSurface
                    }
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => root.offset += w.angleDelta.y > 0 ? -1 : 1
    }
}
