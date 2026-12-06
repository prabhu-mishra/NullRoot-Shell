import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// This month, today on a primary circle. Scroll to page through months.
Card {
    id: root
    padding: 16
    property int offset: 0
    property string style: "month"
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date today: clock.date
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int firstDay: Fmt.offset(shown)          // Settings → Language & region
    readonly property int days: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()

    Column {
        visible: root.style === "month"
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
                             : [0, 6].includes((index % 7 + Fmt.weekStart) % 7) ? Theme.tertiary : Theme.colOnSurface
                    }
                }
            }
        }
    }
    // week: this week as a strip (dots on days with tasks) and what's coming
    readonly property var weekDays: {
        const d = new Date(today.getFullYear(), today.getMonth(), today.getDate())
        const back = Fmt.weekStart === 0 ? d.getDay() : (d.getDay() + 6) % 7
        const out = []
        for (let i = 0; i < 7; i++) out.push(new Date(d.getFullYear(), d.getMonth(), d.getDate() - back + i))
        return out
    }
    function tasksOn(d) { const k = MomoTasks.dayKey(d); return MomoTasks.active.filter(t => t.due && t.due.slice(0, 10) === k) }
    Column {
        visible: root.style === "week"
        width: 300
        spacing: 10
        StyledText { text: Qt.formatDate(root.today, "MMMM"); font.pixelSize: 15; font.weight: Font.DemiBold; color: Theme.primary }
        Row {
            spacing: 4
            Repeater {
                model: root.weekDays
                Rectangle {
                    required property var modelData
                    readonly property bool isToday: modelData.toDateString() === root.today.toDateString()
                    width: 39; height: 64; radius: 20
                    color: isToday ? Theme.primary : Theme.surfaceContainerHigh
                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(parent.parent.modelData, "ddd").slice(0, 2); font.pixelSize: 10
                            color: parent.parent.isToday ? Theme.colOnPrimary : Theme.colOnSurfaceVariant }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData.getDate(); font.pixelSize: 16; font.weight: Font.Bold
                            color: parent.parent.isToday ? Theme.colOnPrimary : Theme.colOnSurface }
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 5; height: 5; radius: 3
                            visible: root.tasksOn(parent.parent.modelData).length > 0
                            color: parent.parent.isToday ? Theme.colOnPrimary : Theme.primary }
                    }
                }
            }
        }
        Repeater {
            model: MomoTasks.active.filter(t => t.due).slice(0, 4)
            Row {
                required property var modelData
                spacing: 10
                Rectangle { width: 4; height: 30; radius: 2; color: MomoTasks.isOverdue(modelData) ? Theme.errorColor : Theme.tertiary }
                Column {
                    StyledText { width: 270; text: modelData.title; elide: Text.ElideRight; font.pixelSize: 13 }
                    StyledText { text: MomoTasks.dueText(modelData); font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                }
            }
        }
        StyledText { visible: !MomoTasks.active.some(t => t.due); text: "Nothing planned. Ask Momo to remind you of something."; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; width: 300; wrapMode: Text.Wrap }
    }

    // today: the date, big
    Row {
        visible: root.style === "today"
        spacing: 16
        Item {
            width: 110; height: 110
            M3Shape { anchors.fill: parent; shape: "cookie9"; color: Theme.primary }
            StyledText { anchors.centerIn: parent; text: root.today.getDate(); font.pixelSize: 52; font.weight: Font.Black; color: Theme.colOnPrimary }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            StyledText { text: Qt.formatDate(root.today, "dddd"); font.pixelSize: 22; font.weight: Font.Bold }
            StyledText { text: Qt.formatDate(root.today, "MMMM yyyy"); font.pixelSize: 14; color: Theme.colOnSurfaceVariant }
            StyledText {
                readonly property int n: MomoTasks.todayList.length
                text: n ? n + " task" + (n > 1 ? "s" : "") + " today" : "Free day"
                font.pixelSize: 12; color: Theme.primary
            }
        }
    }

    MouseArea {
        enabled: root.style === "month"
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => root.offset += w.angleDelta.y > 0 ? -1 : 1
    }
}
