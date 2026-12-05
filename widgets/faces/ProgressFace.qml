import QtQuick
import Quickshell
import "../../config"
import "../../components"

// How much of the day, week, month and year has gone.
Card {
    id: root
    padding: 16
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var parts: {
        const d = clock.date
        const y = d.getFullYear(), mo = d.getMonth()
        const day = (d.getHours() * 60 + d.getMinutes()) / 1440
        const week = (((d.getDay() + 6) % 7) + day) / 7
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
        spacing: 10
        StyledText { text: "Time gone"; font.pixelSize: 15; font.weight: Font.DemiBold; color: Theme.primary }
        Repeater {
            model: root.parts
            Row {
                required property var modelData
                spacing: 10
                StyledText { text: modelData.name; width: 48; color: Theme.colOnSurfaceVariant }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170; height: 12; radius: 6
                    color: Theme.surfaceContainerHighest
                    Rectangle {
                        height: parent.height; radius: 6
                        width: Math.max(height, parent.width * modelData.v)
                        color: modelData.c
                    }
                }
                StyledText { text: Math.floor(modelData.v * 100) + "%"; width: 36; horizontalAlignment: Text.AlignRight; font.weight: Font.DemiBold }
            }
        }
    }
}
