import QtQuick
import QtQuick.Shapes
import "../../../config"
import "../../../components"
import "../../../services"

// graph: download and upload over the last minute · compact: just the numbers.
Card {
    id: root
    property string style: "graph"
    padding: 16
    readonly property real peak: Math.max(65536, ...WidgetData.rxHist, ...WidgetData.txHist)

    component Speed: Row {
        property string icon
        property string label
        property color tint
        spacing: 8
        Rectangle { width: 30; height: 30; radius: 15; color: Theme.withAlpha(parent.tint, 0.2); anchors.verticalCenter: parent.verticalCenter
            MaterialIcon { anchors.centerIn: parent; text: parent.parent.icon; size: 18; color: parent.parent.tint } }
        Column {
            StyledText { text: parent.parent.label; font.pixelSize: 15; font.weight: Font.Bold; font.features: { "tnum": 1 } }
            StyledText { text: parent.parent.icon === "download" ? "Down" : "Up"; font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
        }
    }

    Column {
        spacing: 10
        Row {
            spacing: 20
            Speed { icon: "download"; label: WidgetData.rate(WidgetData.rx); tint: Theme.primary }
            Speed { icon: "upload"; label: WidgetData.rate(WidgetData.tx); tint: Theme.tertiary }
        }
        Item {
            id: graph
            visible: root.style === "graph"
            width: 280; height: 80
            function pts(h) {
                const out = [Qt.point(0, height)]
                const n = Math.max(1, h.length - 1)
                h.forEach((v, i) => out.push(Qt.point((60 - h.length + i) / 59 * width, height - 4 - v / root.peak * (height - 8))))
                out.push(Qt.point(width, height))
                return out
            }
            Rectangle { anchors.fill: parent; radius: Theme.r(12); color: Theme.surfaceContainerHigh }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Theme.tertiary; strokeWidth: 2; fillColor: Theme.withAlpha(Theme.tertiary, 0.15)
                    PathPolyline { path: graph.pts(WidgetData.txHist) } }
                ShapePath { strokeColor: Theme.primary; strokeWidth: 2; fillColor: Theme.withAlpha(Theme.primary, 0.2)
                    PathPolyline { path: graph.pts(WidgetData.rxHist) } }
            }
        }
        StyledText { text: (Net.kind === "wifi" ? Net.name + " · " + Net.signal + "%" : Net.kind === "ethernet" ? "Ethernet" : "Offline"); font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
    }
}
