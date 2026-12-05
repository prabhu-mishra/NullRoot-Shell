import QtQuick
import "../config"

// M3 Expressive slider with a bar handle that splits the track.
// moved(v) fires while dragging; committed(v) once on release.
Item {
    id: root
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property real value: 0
    signal moved(real v)
    signal committed(real v)

    implicitWidth: 240
    implicitHeight: 40
    property real shown: value
    onValueChanged: if (!mouse.pressed) shown = value
    readonly property real frac: to > from ? Math.max(0, Math.min(1, (shown - from) / (to - from))) : 0
    readonly property real hx: frac * (width - 4)

    function valueAt(x) {
        let v = from + Math.max(0, Math.min(1, x / width)) * (to - from)
        if (stepSize > 0) v = Math.round((v - from) / stepSize) * stepSize + from
        return Math.max(from, Math.min(to, v))
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0; width: Math.max(0, root.hx - 6); height: 16
        radius: Theme.r(8)
        color: Theme.primary
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: root.hx + 10; width: Math.max(0, root.width - x); height: 16
        radius: Theme.r(8)
        color: Theme.secondaryContainer
    }
    Rectangle {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        x: root.hx
        width: mouse.pressed ? 3 : 4; height: 40
        radius: 2
        color: Theme.primary
    }
    MouseArea {
        id: mouse
        anchors { fill: parent; leftMargin: -6; rightMargin: -6 }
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
