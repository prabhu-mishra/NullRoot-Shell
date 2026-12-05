import QtQuick
import QtQuick.Shapes
import "../config"

// M3 Expressive linear progress: the filled part is a moving wave (or flat
// when `wavy` is off), a gap, then the track with a stop dot at its end.
// indeterminate: a wave segment runs along the track.
Item {
    id: root
    property real value: 0                 // 0..1
    property bool wavy: true
    property bool indeterminate: false
    property color color: Theme.primary
    property color trackColor: Theme.withAlpha(color, 0.24)
    property real thickness: 4
    property real amplitude: 3
    property real wavelength: 28
    property real gap: 4
    property bool stopDot: true
    implicitHeight: thickness + amplitude * 2 + 2
    implicitWidth: 200

    // smooth value, wave height grows / settles
    property real shown: Math.max(0, Math.min(1, value))
    Behavior on shown { enabled: !root.indeterminate; NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
    property real amp: wavy ? amplitude : 0
    Behavior on amp { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
    property real phase: 0
    NumberAnimation on phase { running: root.visible && Theme.animate && (root.wavy || root.indeterminate); from: 0; to: Math.PI * 2; duration: 1400; loops: Animation.Infinite }
    // indeterminate: head and tail chase along
    property real runner: 0
    NumberAnimation on runner { running: root.visible && root.indeterminate; from: 0; to: 1; duration: 1600; loops: Animation.Infinite }
    readonly property real a: indeterminate ? Math.max(0, Math.min(1, runner * 1.5 - 0.5)) : 0
    readonly property real b: indeterminate ? Math.min(1, runner * 1.5) : shown

    readonly property real cy: height / 2
    readonly property real x0: a * width + (a > 0 ? thickness / 2 : thickness / 2)
    readonly property real x1: Math.max(x0, b * width - thickness / 2)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // track (after the gap), then before the active part when indeterminate
        ShapePath {
            strokeColor: root.trackColor; strokeWidth: root.thickness; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            startX: Math.min(root.width - root.thickness / 2, root.x1 + root.gap + root.thickness); startY: root.cy
            PathLine { x: root.width - root.thickness / 2; y: root.cy }
        }
        ShapePath {
            strokeColor: root.indeterminate && root.a > 0.02 ? root.trackColor : "transparent"
            strokeWidth: root.thickness; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            startX: root.thickness / 2; startY: root.cy
            PathLine { x: Math.max(root.thickness / 2, root.x0 - root.gap - root.thickness); y: root.cy }
        }
        // active wave
        ShapePath {
            strokeColor: root.b - root.a > 0.002 ? root.color : "transparent"
            strokeWidth: root.thickness; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"
            PathPolyline {
                path: {
                    const pts = [], step = 2
                    const k = Math.PI * 2 / root.wavelength
                    for (let x = root.x0; x <= root.x1 + 0.01; x += step)
                        pts.push(Qt.point(x, root.cy + root.amp * Math.sin(k * x - root.phase)))
                    if (pts.length < 2) pts.push(Qt.point(root.x0 + 0.1, root.cy))
                    return pts
                }
            }
        }
    }
    // stop indicator at the end of the track
    Rectangle {
        visible: root.stopDot && !root.indeterminate && root.shown < 0.98
        width: root.thickness; height: width; radius: width / 2
        x: root.width - width; y: root.cy - height / 2
        color: root.color
    }
}
