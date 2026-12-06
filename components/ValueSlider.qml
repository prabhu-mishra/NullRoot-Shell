import QtQuick
import QtQuick.Shapes
import "../config"

// M3 Expressive slider: the active track is a moving wave, a gap, the bar
// handle, another gap, then the inactive track with a stop dot at its end.
// The handle squeezes while held and a value bubble rises above it.
// moved(v) fires while dragging; committed(v) once on release.
Item {
    id: root
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property real value: 0
    property bool wavy: true
    property var format: null              // v => text for the bubble (optional)
    signal moved(real v)
    signal committed(real v)

    implicitWidth: 240
    implicitHeight: 40
    property real shown: value
    onValueChanged: if (!mouse.pressed) shown = value
    readonly property real frac: to > from ? Math.max(0, Math.min(1, (shown - from) / (to - from))) : 0
    // the drawn position follows with a little spring
    property real pos: frac
    Behavior on pos { enabled: !mouse.pressed; SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.001 } }
    readonly property real hx: pos * (width - 4)

    readonly property bool held: mouse.pressed
    readonly property bool hot: mouse.containsMouse || held
    readonly property real cy: height / 2
    readonly property real thick: 8
    readonly property real gap: 6

    // wave: grows a bit while held, flattens near the ends so it doesn't poke out
    property real amp: wavy ? (held ? 4 : 3) : 0
    Behavior on amp { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
    property real phase: 0
    NumberAnimation on phase {
        running: root.visible && root.wavy && Theme.animate
        from: 0; to: Math.PI * 2; duration: root.held ? 800 : 1600; loops: Animation.Infinite
    }

    function valueAt(x) {
        let v = from + Math.max(0, Math.min(1, x / width)) * (to - from)
        if (stepSize > 0) v = Math.round((v - from) / stepSize) * stepSize + from
        return Math.max(from, Math.min(to, v))
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // inactive track
        ShapePath {
            strokeColor: Theme.secondaryContainer
            strokeWidth: root.thick; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            startX: Math.min(root.width - root.thick / 2, root.hx + 4 + root.gap + root.thick / 2); startY: root.cy
            PathLine { x: root.width - root.thick / 2; y: root.cy }
        }
        // active track, waving
        ShapePath {
            strokeColor: root.hx - root.gap > root.thick / 2 + 1 ? Theme.primary : "transparent"
            strokeWidth: root.thick; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"
            PathPolyline {
                path: {
                    const pts = [], x0 = root.thick / 2, x1 = Math.max(x0 + 0.1, root.hx - root.gap - root.thick / 2)
                    const k = Math.PI * 2 / 30
                    for (let x = x0; x <= x1 + 0.01; x += 2) {
                        // fade the wave in over the first and out over the last 12 px
                        const edge = Math.min(1, (x - x0) / 12, (x1 - x) / 12)
                        pts.push(Qt.point(x, root.cy + root.amp * Math.max(0, edge) * Math.sin(k * x - root.phase)))
                    }
                    if (pts.length < 2) pts.push(Qt.point(x0 + 0.1, root.cy))
                    return pts
                }
            }
        }
    }
    // stop dot at the end of the inactive track
    Rectangle {
        visible: root.pos < 0.97
        width: 4; height: 4; radius: 2
        x: root.width - root.thick / 2 - 2; y: root.cy - 2
        color: Theme.primary
    }
    // bar handle: squeezes when held, stretches a touch on hover
    Rectangle {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        x: root.hx + (4 - width) / 2
        width: root.held ? 2 : 4
        height: root.held ? 44 : root.hot ? 40 : 36
        radius: width / 2
        color: Theme.primary
        Behavior on width { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutBack } }
        Behavior on height { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutBack; easing.overshoot: 2 } }
    }
    // value bubble
    Rectangle {
        id: bubble
        readonly property string txt: root.format ? root.format(root.shown)
            : (root.to - root.from <= 1.5 ? Math.round(root.shown * 100) + "%" : String(Math.round(root.shown * 10) / 10))
        width: Math.max(36, label.implicitWidth + 18); height: 30
        radius: height / 2
        color: Theme.inverseSurface
        x: Math.max(-6, Math.min(root.width - width + 6, root.hx + 2 - width / 2))
        y: root.cy - 22 - height - (root.held ? 4 : 0)
        z: 10
        opacity: root.held ? 1 : 0
        scale: root.held ? 1 : 0.5
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: Theme.dur(150) } }
        Behavior on scale { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
        Behavior on y { NumberAnimation { duration: Theme.dur(200) } }
        StyledText {
            id: label
            anchors.centerIn: parent
            text: bubble.txt
            font.pixelSize: 13; font.weight: Font.DemiBold
            color: Theme.colInverseOnSurface
        }
    }
    MouseArea {
        id: mouse
        anchors { fill: parent; leftMargin: -6; rightMargin: -6 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(m) { return root.valueAt(m.x - 6) }
        onPressed: m => { root.shown = at(m); root.moved(root.shown) }
        onPositionChanged: m => { if (pressed) { root.shown = at(m); root.moved(root.shown) } }
        onReleased: root.committed(root.shown)
        onWheel: w => {
            const st = root.stepSize > 0 ? root.stepSize : (root.to - root.from) / 20
            root.shown = Math.max(root.from, Math.min(root.to, root.shown + (w.angleDelta.y > 0 ? st : -st)))
            root.moved(root.shown); root.committed(root.shown)
        }
    }
}
