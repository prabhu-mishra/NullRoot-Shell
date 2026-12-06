import QtQuick
import QtQuick.Shapes
import "../../config"
import "../../components"
import "../../services"

// What you're listening to, as moving bars (cava).
// bars: from the bottom · mirror: from the middle · wave: a smooth line.
Card {
    id: root
    property string style: "bars"
    padding: 16
    readonly property var b: WidgetData.bars.length ? WidgetData.bars : Array(WidgetData.barCount).fill(0)
    readonly property real w: 340
    readonly property real h: 110

    Item {
        width: root.w; height: root.h
        // bars and mirror
        Row {
            visible: root.style !== "wave"
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: root.b.length
                Item {
                    required property int index
                    width: (root.w - 3 * (root.b.length - 1)) / root.b.length
                    height: root.h
                    Rectangle {
                        readonly property real v: Math.max(0.03, root.b[index] ?? 0)
                        width: parent.width
                        height: (root.style === "mirror" ? root.h : root.h) * v
                        radius: width / 2
                        y: root.style === "mirror" ? (root.h - height) / 2 : root.h - height
                        color: Qt.rgba(Theme.primary.r + (Theme.tertiary.r - Theme.primary.r) * index / root.b.length,
                                       Theme.primary.g + (Theme.tertiary.g - Theme.primary.g) * index / root.b.length,
                                       Theme.primary.b + (Theme.tertiary.b - Theme.primary.b) * index / root.b.length, 1)
                        Behavior on height { NumberAnimation { duration: 60 } }
                    }
                }
            }
        }
        // wave
        Shape {
            visible: root.style === "wave"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.primary; strokeWidth: 3; fillColor: Theme.withAlpha(Theme.primary, 0.15)
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: {
                        const n = root.b.length, out = [Qt.point(0, root.h)]
                        for (let i = 0; i < n; i++) out.push(Qt.point(i / (n - 1) * root.w, root.h - 6 - (root.b[i] ?? 0) * (root.h - 12)))
                        out.push(Qt.point(root.w, root.h))
                        return out
                    }
                }
            }
        }
        Column {
            visible: WidgetData.cavaMissing
            anchors.centerIn: parent
            spacing: 6
            StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "The visualiser needs cava"; font.pixelSize: 13 }
            Chip { anchors.horizontalCenter: parent.horizontalCenter; size: 30; icon: "download"; text: "Install cava"; filled: true
                onClicked: { Ui.pkgQuery = "cava"; Ui.open("packages") } }
        }
    }
}
