import QtQuick
import QtQuick.Shapes
import "../config"

// M3 Expressive "cookie / clover / sunny" shapes: a circle whose radius
// ripples `lobes` times. depth 0 = circle. Animate depth to morph.
Shape {
    id: root
    property int lobes: 8
    property real depth: 0.08
    property color color: Theme.primary
    preferredRendererType: Shape.CurveRenderer

    readonly property var points: {
        const pts = []
        const n = 240
        const cx = width / 2, cy = height / 2
        const r0 = Math.min(width, height) / 2 / (1 + depth)
        for (let i = 0; i <= n; i++) {
            const t = i / n * Math.PI * 2
            const r = r0 * (1 + depth * Math.cos(lobes * t))
            pts.push(Qt.point(cx + r * Math.cos(t), cy + r * Math.sin(t)))
        }
        return pts
    }

    ShapePath {
        fillColor: root.color
        strokeWidth: -1
        PathPolyline { path: root.points }
    }
}
