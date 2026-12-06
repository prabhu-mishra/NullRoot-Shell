import QtQuick
import QtQuick.Shapes
import "../../../config"
import "../../../components"
import "../../../services"

// rings: CPU / RAM / disk gauges · bars: labelled meters.
Card {
    id: root
    property string style: "rings"
    padding: 16

    Loader { sourceComponent: root.style === "bars" ? barsC : root.style === "graph" ? graphC : ringsC }

    Component {
        id: ringsC
    Row {
        spacing: 14
        CircleGauge { value: SysStats.cpu; icon: "memory"; label: "CPU" }
        CircleGauge { value: SysStats.mem; icon: "memory_alt"; label: "RAM"; accent: Theme.tertiary }
        CircleGauge { value: SysStats.disk; icon: "hard_drive"; label: "Disk"; accent: Theme.secondary }
    }
    }

    Component {
        id: barsC
    Column {
        spacing: 12
        Repeater {
            model: [
                { name: "CPU",  icon: "memory",     v: SysStats.cpu,  sub: Math.round(SysStats.cpu * 100) + "%" },
                { name: "RAM",  icon: "memory_alt", v: SysStats.mem,  sub: SysStats.memText },
                { name: "Disk", icon: "hard_drive", v: SysStats.disk, sub: SysStats.diskText }
            ]
            Column {
                required property var modelData
                spacing: 5
                Row {
                    spacing: 6
                    MaterialIcon { text: modelData.icon; size: 16; fill: 1; color: Theme.primary }
                    StyledText { text: modelData.name; font.weight: Font.DemiBold; width: 150 }
                    StyledText { text: modelData.sub; color: Theme.colOnSurfaceVariant; font.pixelSize: 12; width: 90; horizontalAlignment: Text.AlignRight }
                }
                WavyProgress {
                    width: 268; thickness: 6; amplitude: 2.5
                    trackColor: Theme.surfaceContainerHighest
                    value: modelData.v
                }
            }
        }
    }
    }

    // graph: CPU and memory over the last two minutes
    Component {
        id: graphC
        Column {
            spacing: 8
            Row {
                spacing: 18
                Repeater {
                    model: [{ n: "CPU", v: SysStats.cpu, c: Theme.primary }, { n: "RAM", v: SysStats.mem, c: Theme.tertiary }, { n: "Disk", v: SysStats.disk, c: Theme.secondary }]
                    Row {
                        required property var modelData
                        spacing: 6
                        Rectangle { width: 10; height: 10; radius: 5; color: modelData.c; anchors.verticalCenter: parent.verticalCenter }
                        StyledText { text: modelData.n + " " + Math.round(modelData.v * 100) + "%"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                }
            }
            Item {
                id: plot
                width: 300; height: 100
                function pts(h) {
                    const out = [Qt.point(0, height)]
                    h.forEach((v, i) => out.push(Qt.point((60 - h.length + i) / 59 * width, height - 3 - v * (height - 6))))
                    out.push(Qt.point(width, height))
                    return out
                }
                Rectangle { anchors.fill: parent; radius: Theme.r(12); color: Theme.surfaceContainerHigh }
                Repeater { model: 3; Rectangle { required property int index; y: (index + 1) * plot.height / 4; width: plot.width; height: 1; color: Theme.withAlpha(Theme.outlineVariant, 0.5) } }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Theme.tertiary; strokeWidth: 2; fillColor: Theme.withAlpha(Theme.tertiary, 0.12)
                        PathPolyline { path: plot.pts(SysStats.memHist) } }
                    ShapePath { strokeColor: Theme.primary; strokeWidth: 2.5; fillColor: Theme.withAlpha(Theme.primary, 0.2)
                        PathPolyline { path: plot.pts(SysStats.cpuHist) } }
                }
            }
            StyledText { text: "Up " + SysStats.uptime; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
        }
    }
}
