import QtQuick
import QtQuick.Shapes
import "../../../config"
import "../../../components"
import "../../../services"

// What you're listening to, as moving bars (cava).
// bars: from the bottom · mirror: from the middle · wave: a smooth line.
Card {
    id: root
    property string style: "bars"
    padding: 16
    readonly property var b: WidgetData.bars.length ? WidgetData.bars : Array(WidgetData.barCount).fill(0)
    readonly property real w: style === "ring" ? 220 : 340
    readonly property real h: style === "ring" ? 220 : style === "aurora" ? 140 : 110
    readonly property real bass: (b[0] + b[1] + b[2] + b[3]) / 4
    property real phase: 0
    NumberAnimation on phase { running: root.style === "aurora"; from: 0; to: Math.PI * 2; duration: 9000; loops: Animation.Infinite }
    function mixc(a, c, t) { return Qt.rgba(a.r + (c.r - a.r) * t, a.g + (c.g - a.g) * t, a.b + (c.b - a.b) * t, 1) }

    // one aurora curtain: the bars smoothed, plus a slow sway
    function curtain(off, gain) {
        const n = 48, out = [Qt.point(0, h)]
        for (let i = 0; i <= n; i++) {
            const t = i / n
            const k = t * (b.length - 1), i0 = Math.floor(k), f = k - i0
            const v = (b[i0] ?? 0) * (1 - f) + (b[Math.min(b.length - 1, i0 + 1)] ?? 0) * f
            const sway = 0.5 + 0.5 * Math.sin(t * 6 + phase + off)
            out.push(Qt.point(t * w, h - 8 - (0.18 + 0.25 * sway + v * 0.6) * gain * (h - 16)))
        }
        out.push(Qt.point(w, h))
        return out
    }
    Item {
        width: root.w; height: root.h
        // bars and mirror
        Row {
            visible: root.style === "bars" || root.style === "mirror"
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
        // ring: bars all the way round, a shape in the middle that beats with the bass
        Item {
            visible: root.style === "ring"
            anchors.fill: parent
            M3Shape {
                anchors.centerIn: parent
                width: 84 + root.bass * 30; height: width
                shape: "cookie12"
                color: Theme.primaryContainer
                Behavior on width { NumberAnimation { duration: 80 } }
                RotationAnimation on rotation { from: 0; to: 360; duration: 20000; loops: Animation.Infinite; running: root.style === "ring" }
                MaterialIcon { anchors.centerIn: parent; text: "graphic_eq"; size: 28; color: Theme.colOnPrimaryContainer }
            }
            Repeater {
                model: root.style === "ring" ? root.b.length * 2 : 0
                Rectangle {
                    required property int index
                    // mirror the bars so the ring closes without a seam
                    readonly property real v: Math.max(0.04, root.b[index < root.b.length ? index : root.b.length * 2 - 1 - index] ?? 0)
                    width: 4; radius: 2
                    height: 8 + v * 46
                    x: root.w / 2 - width / 2
                    y: root.h / 2 - 58 - height
                    color: root.mixc(Theme.primary, Theme.tertiary, v)
                    transform: Rotation { origin.x: 2; origin.y: 58 + height; angle: index * 360 / (root.b.length * 2) }
                    Behavior on height { NumberAnimation { duration: 60 } }
                }
            }
        }
        // dots: columns of dots that light from the bottom
        Row {
            visible: root.style === "dots"
            anchors.centerIn: parent
            spacing: 3
            Repeater {
                model: root.style === "dots" ? root.b.length : 0
                Column {
                    id: dcol
                    required property int index
                    readonly property int lit: Math.round((root.b[index] ?? 0) * 10)
                    spacing: 3
                    Repeater {
                        model: 10
                        Rectangle {
                            required property int index
                            width: (root.w - 3 * (root.b.length - 1)) / root.b.length; height: 8; radius: 4
                            color: 9 - index < dcol.lit ? root.mixc(Theme.primary, Theme.errorColor, (9 - index) / 9) : Theme.withAlpha(Theme.colOnSurface, 0.06)
                        }
                    }
                }
            }
        }
        // aurora: three soft curtains that sway and rise with the music
        Shape {
            visible: root.style === "aurora"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 0; strokeColor: "transparent"
                fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: root.h
                    GradientStop { position: 0; color: Theme.withAlpha(Theme.tertiary, 0.0) } GradientStop { position: 1; color: Theme.withAlpha(Theme.tertiary, 0.55) } }
                PathPolyline { path: root.curtain(0.0, 0.9) }
            }
            ShapePath {
                strokeWidth: 0; strokeColor: "transparent"
                fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: root.h
                    GradientStop { position: 0; color: Theme.withAlpha(Theme.secondary, 0.0) } GradientStop { position: 1; color: Theme.withAlpha(Theme.secondary, 0.5) } }
                PathPolyline { path: root.curtain(2.1, 0.75) }
            }
            ShapePath {
                strokeColor: Theme.withAlpha(Theme.primary, 0.9); strokeWidth: 2
                fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: root.h
                    GradientStop { position: 0; color: Theme.withAlpha(Theme.primary, 0.05) } GradientStop { position: 1; color: Theme.withAlpha(Theme.primary, 0.6) } }
                PathPolyline { path: root.curtain(4.2, 1.0) }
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
