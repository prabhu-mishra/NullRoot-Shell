import QtQuick
import QtQuick.Shapes
import "../config"

// M3 Expressive circular progress: the filled arc ripples (wavy), with a gap
// before the track. indeterminate: a rippling arc that grows, shrinks and turns.
Item {
    id: root
    property real value: 0                 // 0..1
    property bool wavy: true
    property bool indeterminate: false
    property color color: Theme.primary
    property color trackColor: Theme.surfaceContainerHighest
    property real thickness: 5
    property real amplitude: 1.6
    property int waves: 0                  // 0 = from the size
    property real startAngle: -90          // degrees, 0 = right
    property real gapDeg: 14
    implicitWidth: 48; implicitHeight: 48

    property real shown: Math.max(0, Math.min(1, value))
    Behavior on shown { enabled: !root.indeterminate; NumberAnimation { duration: Theme.dur(600); easing.type: Easing.OutCubic } }
    property real amp: wavy ? amplitude : 0
    Behavior on amp { NumberAnimation { duration: Theme.dur(400) } }
    property real phase: 0
    NumberAnimation on phase { running: root.visible && Theme.animate && (root.wavy || root.indeterminate); from: 0; to: Math.PI * 2; duration: 2000; loops: Animation.Infinite }
    property real turn: 0
    NumberAnimation on turn { running: root.visible && root.indeterminate; from: 0; to: 360; duration: 1500; loops: Animation.Infinite }
    property real breathe: 0
    SequentialAnimation on breathe {
        running: root.visible && root.indeterminate; loops: Animation.Infinite
        NumberAnimation { from: 0.1; to: 0.75; duration: 700; easing.type: Easing.InOutCubic }
        NumberAnimation { from: 0.75; to: 0.1; duration: 700; easing.type: Easing.InOutCubic }
    }

    readonly property real frac: indeterminate ? breathe : shown
    readonly property real start: (indeterminate ? turn - 90 : startAngle)
    readonly property real r: Math.min(width, height) / 2 - thickness / 2 - amplitude
    readonly property int n: waves > 0 ? waves : Math.max(6, Math.round(2 * Math.PI * r / 11))

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // track: the rest of the circle, minus a gap at each end
        ShapePath {
            strokeColor: root.indeterminate ? "transparent" : root.trackColor
            strokeWidth: root.thickness; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r
                startAngle: root.start + 360 * root.frac + (root.frac > 0.001 ? root.gapDeg : 0)
                sweepAngle: Math.max(0, 360 * (1 - root.frac) - (root.frac > 0.001 ? 2 * root.gapDeg : 0))
            }
        }
        // the active arc, rippling
        ShapePath {
            strokeColor: root.frac > 0.002 ? root.color : "transparent"
            strokeWidth: root.thickness; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"
            PathPolyline {
                path: {
                    const pts = [], cx = root.width / 2, cy = root.height / 2
                    const a0 = root.start * Math.PI / 180, sweep = 2 * Math.PI * Math.min(0.999, root.frac)
                    const steps = Math.max(2, Math.ceil(sweep / (Math.PI * 2) * 180))
                    for (let i = 0; i <= steps; i++) {
                        const t = a0 + sweep * i / steps
                        const rr = root.r + root.amp * Math.sin(root.n * (t - a0) - root.phase)
                        pts.push(Qt.point(cx + rr * Math.cos(t), cy + rr * Math.sin(t)))
                    }
                    return pts
                }
            }
        }
    }
}
