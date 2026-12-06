import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// How much of the day, week, month and year has gone.
Card {
    id: root
    padding: 16
    property string style: "bars"
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var parts: {
        const d = clock.date
        const y = d.getFullYear(), mo = d.getMonth()
        const day = (d.getHours() * 60 + d.getMinutes()) / 1440
        const week = (Fmt.offset(d) + day) / 7
        const dim = new Date(y, mo + 1, 0).getDate()
        const month = (d.getDate() - 1 + day) / dim
        const start = new Date(y, 0, 1), end = new Date(y + 1, 0, 1)
        const year = (d - start) / (end - start)
        return [
            { name: "Day", v: day, c: Theme.primary },
            { name: "Week", v: week, c: Theme.secondary },
            { name: "Month", v: month, c: Theme.tertiary },
            { name: "Year", v: year, c: Theme.primary }
        ]
    }

    Column {
        visible: root.style === "bars"
        spacing: 10
        StyledText { text: "Time gone"; font.pixelSize: 15; font.weight: Font.DemiBold; color: Theme.primary }
        Repeater {
            model: root.parts
            Row {
                required property var modelData
                spacing: 10
                StyledText { text: modelData.name; width: 48; color: Theme.colOnSurfaceVariant }
                WavyProgress {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170; thickness: 6; amplitude: 2.5
                    trackColor: Theme.surfaceContainerHighest
                    color: modelData.c
                    value: modelData.v
                }
                StyledText { text: Math.floor(modelData.v * 100) + "%"; width: 36; horizontalAlignment: Text.AlignRight; font.weight: Font.DemiBold }
            }
        }
    }

    // rings: day, week, month and year as rings inside each other
    Row {
        visible: root.style === "rings"
        spacing: 16
        Item {
            width: 150; height: 150
            Repeater {
                model: root.parts
                WavyCircle {
                    required property var modelData
                    required property int index
                    anchors.centerIn: parent
                    width: 150 - index * 34; height: width
                    thickness: 9; amplitude: 1.6
                    color: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.errorColor][index]
                    value: modelData.v
                    wavy: index === 0
                }
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: root.parts
                Row {
                    required property var modelData
                    required property int index
                    spacing: 8
                    Rectangle { width: 10; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.errorColor][index] }
                    StyledText { width: 50; text: modelData.name; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                    StyledText { text: Math.floor(modelData.v * 100) + "%"; font.pixelSize: 13; font.weight: Font.Bold }
                }
            }
        }
    }

    // year: one dot per day, the days gone filled
    Column {
        visible: root.style === "year"
        spacing: 8
        readonly property int total: new Date(clock.date.getFullYear(), 1, 29).getMonth() === 1 ? 366 : 365
        readonly property int done: Math.floor(root.parts[3].v * total)
        Row {
            spacing: 8
            StyledText { text: clock.date.getFullYear(); font.pixelSize: 18; font.weight: Font.Black; color: Theme.primary }
            StyledText { anchors.baseline: parent.children[0].baseline; text: parent.parent.done + " days gone · " + (parent.parent.total - parent.parent.done) + " left"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
        }
        Grid {
            columns: 30
            spacing: 3
            Repeater {
                model: parent.parent.total
                Rectangle {
                    required property int index
                    width: 8; height: 8; radius: 4
                    color: index < parent.parent.done ? Theme.primary : index === parent.parent.done ? Theme.tertiary : Theme.surfaceContainerHighest
                }
            }
        }
    }
}
