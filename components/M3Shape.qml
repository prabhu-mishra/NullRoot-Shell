import QtQuick
import QtQuick.Shapes
import "../config"

// Material 3 Expressive shapes, drawn from a radius-per-angle outline so any
// shape can morph smoothly into any other: set `shape` and it springs over.
// Shapes: circle oval pill cookie4 cookie6 cookie7 cookie9 cookie12 clover4
// clover8 sunny softburst flower triangle square diamond pentagon hexagon gem
Shape {
    id: root
    property string shape: "cookie9"
    property color color: Theme.primary
    property int morphDuration: 520
    preferredRendererType: Shape.CurveRenderer

    readonly property int samples: 180
    // every shape this component knows
    readonly property var names: ["circle", "oval", "pill", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "clover4",
                                  "clover8", "sunny", "softburst", "flower", "triangle", "square", "diamond", "pentagon", "hexagon", "gem"]

    // ── outlines ──
    function polygon(t, n, turn) {
        const seg = Math.PI * 2 / n
        const a = ((t - turn) % seg + seg) % seg - seg / 2
        return Math.cos(seg / 2) / Math.cos(a)
    }
    function ellipse(t, a, b, p) {
        const c = Math.abs(Math.cos(t)) / a, s = Math.abs(Math.sin(t)) / b
        return Math.pow(Math.pow(c, p) + Math.pow(s, p), -1 / p)
    }
    function raw(name, t) {
        switch (name) {
        case "circle":    return 1
        case "oval":      return ellipse(t - Math.PI / 4, 1, 0.74, 2)
        case "pill":      return ellipse(t - Math.PI / 4, 1, 0.56, 3.2)
        case "cookie4":   return 1 + 0.15 * Math.cos(4 * t)
        case "cookie6":   return 1 + 0.10 * Math.cos(6 * t)
        case "cookie7":   return 1 + 0.085 * Math.cos(7 * t)
        case "cookie9":   return 1 + 0.07 * Math.cos(9 * t)
        case "cookie12":  return 1 + 0.05 * Math.cos(12 * t)
        case "clover4":   return 0.6 + 0.4 * Math.pow(Math.abs(Math.cos(2 * t)), 0.55)
        case "clover8":   return 0.74 + 0.26 * Math.pow(Math.abs(Math.cos(4 * t)), 0.55)
        case "sunny":     return 1 + 0.075 * (1 - 2 * Math.abs(((8 * t / Math.PI) % 2 + 2) % 2 - 1))
        case "softburst": return 0.8 + 0.2 * Math.pow((1 + Math.cos(10 * t)) / 2, 1.4)
        case "flower":    return 0.78 + 0.22 * Math.pow(Math.abs(Math.cos(3 * t)), 0.7)
        case "triangle":  return polygon(t, 3, -Math.PI / 2)
        case "square":    return polygon(t, 4, Math.PI / 4)
        case "diamond":   return polygon(t, 4, 0) * ellipse(t, 0.8, 1, 2)
        case "pentagon":  return polygon(t, 5, -Math.PI / 2)
        case "hexagon":   return polygon(t, 6, 0)
        case "gem":       return polygon(t, 6, Math.PI / 2) * ellipse(t, 0.86, 1, 2)
        }
        return 1
    }
    // sample, round the corners (circular blur), scale so the widest point is 1
    function outline(name) {
        if (cache[name]) return cache[name]
        const n = samples
        let r = []
        for (let i = 0; i < n; i++) r.push(raw(name, i / n * Math.PI * 2))
        const rounding = /triangle|square|diamond|pentagon|hexagon|gem/.test(name) ? 5 : 1
        for (let pass = 0; pass < 2; pass++) {
            const o = []
            for (let i = 0; i < n; i++) {
                let s = 0
                for (let k = -rounding; k <= rounding; k++) s += r[(i + k + n) % n]
                o.push(s / (2 * rounding + 1))
            }
            r = o
        }
        const max = Math.max(...r)
        r = r.map(v => v / max)
        cache[name] = r
        return r
    }
    property var cache: ({})

    // ── morphing ──
    property var fromR: outline(shape)
    property var toR: fromR
    property real m: 1
    readonly property var radii: {
        const a = fromR, b = toR, k = m
        if (k >= 1) return b
        return b.map((v, i) => a[i] + (v - a[i]) * k)
    }
    onShapeChanged: {
        fromR = radii
        toR = outline(shape)
        m = 0
        morph.restart()
    }
    NumberAnimation {
        id: morph
        target: root; property: "m"; from: 0; to: 1
        duration: Theme.dur(root.morphDuration)
        easing.type: Easing.OutBack; easing.overshoot: 1.3
    }

    ShapePath {
        fillColor: root.color
        strokeWidth: -1
        PathPolyline {
            path: {
                const pts = [], r = root.radii, n = r.length
                const cx = root.width / 2, cy = root.height / 2, R = Math.min(root.width, root.height) / 2
                for (let i = 0; i <= n; i++) {
                    const t = (i % n) / n * Math.PI * 2
                    pts.push(Qt.point(cx + R * r[i % n] * Math.cos(t), cy + R * r[i % n] * Math.sin(t)))
                }
                return pts
            }
        }
    }
}
