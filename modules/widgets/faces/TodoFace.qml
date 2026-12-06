import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Your tasks (the same list Momo keeps: "kal 5 baje gym add kar").
// list: today's tasks with checkboxes and an add field · focus: just the next one.
Card {
    id: root
    property string style: "list"
    padding: 16
    readonly property var list: MomoTasks.todayList.concat(MomoTasks.upcoming).slice(0, 7)
    readonly property int doneToday: MomoTasks.history.filter(t => t.doneAt && new Date(t.doneAt).toDateString() === new Date().toDateString()).length

    Loader { sourceComponent: root.style === "focus" ? focusC : listC }

    Component {
        id: listC
        Column {
            width: 280
            spacing: 6
            Row {
                spacing: 10
                Item {
                    width: 34; height: 34
                    WavyCircle { anchors.fill: parent; thickness: 4; amplitude: 1
                        value: root.doneToday / Math.max(1, root.doneToday + MomoTasks.todayList.length) }
                    StyledText { anchors.centerIn: parent; text: MomoTasks.todayList.length; font.pixelSize: 12; font.weight: Font.Bold }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "To-do"; font.pixelSize: 16; font.weight: Font.Bold }
                    StyledText { text: root.doneToday + " done today"; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                }
            }
            Repeater {
                model: root.list
                Rectangle {
                    required property var modelData
                    width: 280; height: 38
                    radius: Theme.r(12)
                    color: tm.containsMouse ? Theme.withAlpha(Theme.colOnSurface, 0.06) : "transparent"
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MomoTasks.toggle(modelData.id) }
                    Row {
                        x: 6; anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Rectangle {
                            width: 20; height: 20; radius: 6
                            anchors.verticalCenter: parent.verticalCenter
                            color: "transparent"
                            border.width: 2
                            border.color: MomoTasks.isOverdue(modelData) ? Theme.errorColor : Theme.primary
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            StyledText { width: 230; text: modelData.title; elide: Text.ElideRight; font.pixelSize: 13 }
                            StyledText { visible: !!modelData.due; text: MomoTasks.dueText(modelData); font.pixelSize: 10
                                color: MomoTasks.isOverdue(modelData) ? Theme.errorColor : Theme.colOnSurfaceVariant }
                        }
                    }
                }
            }
            StyledText { visible: root.list.length === 0; text: "Nothing to do. Nice."; color: Theme.colOnSurfaceVariant; font.pixelSize: 13; topPadding: 4 }
            TextBox {
                width: 280; implicitHeight: 36
                placeholderText: "Add a task…"
                onAccepted: { if (text.trim()) MomoTasks.add(text.trim(), "", "normal", ""); text = "" }
            }
        }
    }

    Component {
        id: focusC
        Column {
            width: 280
            spacing: 10
            readonly property var t: root.list[0] ?? null
            StyledText { text: t ? "Next up" : "All done"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.primary }
            StyledText { width: 280; text: t ? t.title : "Nothing left on your list today."; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; font.pixelSize: 22; font.weight: Font.Bold }
            StyledText { visible: !!t && !!t.due; text: t ? MomoTasks.dueText(t) : ""; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
            Row {
                visible: !!t
                spacing: 8
                Chip { size: 34; icon: "check"; text: "Done"; filled: true; onClicked: MomoTasks.toggle(parent.parent.t.id) }
                Chip { size: 34; icon: "schedule"; text: "Later"
                    onClicked: { const d = new Date(Date.now() + 3600000); MomoTasks.update(parent.parent.t.id, { due: MomoTasks.stamp(d, true) }) } }
            }
            StyledText { text: (root.list.length > 1 ? (root.list.length - 1) + " more after this · " : "") + root.doneToday + " done today"; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
        }
    }
}
