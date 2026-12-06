import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// Your public GitHub contributions (no token, refreshed hourly).
// graph: the year as a grid · streak: the current streak, big.
// In edit mode, type your username.
Card {
    id: root
    property string style: "graph"
    property var widget: ({})
    padding: 16
    readonly property string user: widget.text ?? ""
    readonly property var g: WidgetData.github[user] ?? null
    onUserChanged: WidgetData.githubFor(user)
    Component.onCompleted: WidgetData.githubFor(user)
    readonly property var lv: [Theme.surfaceContainerHighest, Theme.withAlpha(Theme.primary, 0.35), Theme.withAlpha(Theme.primary, 0.6), Theme.withAlpha(Theme.primary, 0.82), Theme.primary]

    Column {
        spacing: 10
        Row {
            spacing: 8
            MaterialIcon { text: "commit"; size: 18; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
            StyledText { text: root.user || "GitHub"; font.pixelSize: 14; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            StyledText { visible: !!root.g?.total; text: "· " + (root.g?.total ?? 0) + " this year"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
        }
        StyledText {
            visible: !root.user || !!root.g?.error || !root.g
            text: !root.user ? "Edit widgets and type your GitHub username" : root.g?.error ?? "Loading…"
            font.pixelSize: 12; color: Theme.colOnSurfaceVariant
        }
        // the year: columns are weeks, rows Sunday..Saturday
        Grid {
            id: grid
            visible: root.style === "graph" && !!root.g?.days
            rows: 7
            flow: Grid.TopToBottom
            spacing: 2
            readonly property var days: root.g?.days?.slice(-7 * 26) ?? []
            readonly property int lead: days.length ? new Date(days[0][0] + "T12:00").getDay() : 0
            Repeater {
                model: grid.lead + grid.days.length
                Rectangle {
                    required property int index
                    readonly property var d: index >= grid.lead ? grid.days[index - grid.lead] : null
                    width: 10; height: 10; radius: 3
                    color: d ? root.lv[d[1]] : "transparent"
                }
            }
        }
        Row {
            visible: root.style === "streak" && !!root.g?.days
            spacing: 18
            Item {
                width: 110; height: 110
                M3Shape { anchors.fill: parent; shape: "sunny"; color: Theme.primaryContainer }
                Column {
                    anchors.centerIn: parent
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: root.g?.streak ?? 0; font.pixelSize: 40; font.weight: Font.Black; color: Theme.colOnPrimaryContainer }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "day streak"; font.pixelSize: 11; color: Theme.colOnPrimaryContainer }
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                StyledText { text: "Best " + (root.g?.best ?? 0) + " days"; font.pixelSize: 14; font.weight: Font.DemiBold }
                Row {
                    spacing: 3
                    Repeater {
                        model: root.g?.days?.slice(-14) ?? []
                        Rectangle { required property var modelData; width: 9; height: 22; radius: 4; color: root.lv[modelData[1]] }
                    }
                }
                StyledText { text: "last two weeks"; font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
            }
        }
        TextBox {
            visible: Ui.widgetEdit && !!root.widget.id      // not in gallery previews
            width: 260; implicitHeight: 34
            text: root.user
            placeholderText: "GitHub username"
            onAccepted: Widgets.update(root.widget.id, { text: text.trim() })
        }
    }
    MouseArea { anchors.fill: parent; z: -1; enabled: !Ui.widgetEdit && !!root.user; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally("https://github.com/" + root.user) }
}
