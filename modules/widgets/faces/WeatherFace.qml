import QtQuick
import QtQuick.Shapes
import "../../../config"
import "../../../components"
import "../../../services"

// now: big temperature and today's range · hourly: a temperature curve for
// the next 12 hours · week: the next days with their range bars.
Card {
    id: root
    property string style: "now"
    padding: 18
    readonly property var n: Weather.now
    readonly property string u: Weather.unit

    Loader { sourceComponent: !Weather.ready ? emptyC : root.style === "hourly" ? hourlyC : root.style === "week" ? weekC : nowC }

    Component {
        id: emptyC
        Row {
            spacing: 12
            MaterialIcon { text: "location_off"; size: 32; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
            Column {
                StyledText { text: "No weather yet"; font.pixelSize: 15; font.weight: Font.DemiBold }
                StyledText { text: "Pick your place in Settings → Language & region"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
            }
        }
    }

    Component {
        id: nowC
        Row {
            spacing: 18
            Item {
                width: 96; height: 96
                M3Shape { anchors.fill: parent; shape: "sunny"; color: Theme.primaryContainer
                    RotationAnimation on rotation { from: 0; to: 360; duration: 60000; loops: Animation.Infinite } }
                MaterialIcon { anchors.centerIn: parent; text: Weather.icon(root.n.code, root.n.isDay); fill: 1; size: 46; color: Theme.colOnPrimaryContainer }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                StyledText { text: Math.round((root.n?.temp ?? 0)) + root.u; font.pixelSize: 46; font.weight: Font.Black; color: Theme.primary }
                StyledText { text: Weather.words((root.n?.code ?? 0)) + " · feels " + Math.round((root.n?.feels ?? 0)) + root.u; font.pixelSize: 13; font.weight: Font.DemiBold }
                StyledText {
                    text: (Weather.days[0] ? "↑" + Math.round(Weather.days[0].max) + "  ↓" + Math.round(Weather.days[0].min) + "  ·  " : "")
                          + Math.round((root.n?.humidity ?? 0)) + "% · " + Math.round((root.n?.wind ?? 0)) + (Config.o.weatherUnit === "f" ? " mph" : " km/h")
                    font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                }
                StyledText { text: Config.o.weatherPlace; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
            }
        }
    }

    Component {
        id: hourlyC
        Column {
            spacing: 8
            readonly property var hs: Weather.hours.slice(0, 12)
            readonly property real lo: Math.min(...hs.map(h => h.temp))
            readonly property real hi: Math.max(...hs.map(h => h.temp))
            Row {
                spacing: 8
                MaterialIcon { text: Weather.icon(root.n.code, root.n.isDay); fill: 1; size: 22; color: Theme.primary }
                StyledText { text: Math.round(root.n.temp) + root.u + "  " + Weather.words(root.n.code); font.pixelSize: 15; font.weight: Font.DemiBold }
            }
            Item {
                id: plot
                width: 12 * 34; height: 110
                readonly property var hs: parent.hs
                function px(i) { return i * 34 + 17 }
                function py(t) { return 34 + (1 - (t - parent.lo) / Math.max(1, parent.hi - parent.lo)) * 40 }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.primary; strokeWidth: 3; fillColor: "transparent"
                        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                        PathPolyline { path: plot.hs.map((h, i) => Qt.point(plot.px(i), plot.py(h.temp))) }
                    }
                }
                Repeater {
                    model: plot.hs
                    Item {
                        required property var modelData
                        required property int index
                        x: index * 34; width: 34; height: plot.height
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; y: plot.py(modelData.temp) - 26; text: Math.round(modelData.temp) + "°"; font.pixelSize: 11; font.weight: Font.Bold }
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: plot.py(modelData.temp) - 4; width: 8; height: 8; radius: 4; color: Theme.primary }
                        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 84 - 6; text: Weather.icon(modelData.code); size: 16; color: Theme.colOnSurfaceVariant }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; y: 96; text: String(modelData.time).slice(11, 13); font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                    }
                }
            }
        }
    }

    Component {
        id: weekC
        Column {
            spacing: 6
            readonly property real lo: Math.min(...Weather.days.map(d => d.min))
            readonly property real hi: Math.max(...Weather.days.map(d => d.max))
            Repeater {
                model: Weather.days
                Row {
                    required property var modelData
                    required property int index
                    spacing: 10
                    readonly property real span: Math.max(1, parent.hi - parent.lo)
                    StyledText { width: 44; text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date + "T12:00"), "ddd"); font.pixelSize: 13; font.weight: index === 0 ? Font.Bold : Font.Normal; anchors.verticalCenter: parent.verticalCenter }
                    MaterialIcon { text: Weather.icon(modelData.code); size: 20; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                    StyledText { width: 30; horizontalAlignment: Text.AlignRight; text: Math.round(modelData.min) + "°"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle {
                        width: 120; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter
                        color: Theme.surfaceContainerHighest
                        Rectangle {
                            x: (modelData.min - parent.parent.parent.lo) / parent.parent.span * parent.width
                            width: Math.max(8, (modelData.max - modelData.min) / parent.parent.span * parent.width)
                            height: parent.height; radius: 4
                            gradient: Gradient { orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Theme.tertiary } GradientStop { position: 1; color: Theme.primary } }
                        }
                    }
                    StyledText { width: 30; text: Math.round(modelData.max) + "°"; font.pixelSize: 12; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                    StyledText { visible: (modelData.rain ?? 0) >= 30; text: modelData.rain + "%"; font.pixelSize: 11; color: Theme.tertiary; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }
}
