import QtQuick
import "../config"

// M3 Expressive slider: thick rounded track, filled part carries the icon.
// Click, drag or scroll. Emits moved(v) — the owner decides what to set.
Item {
    id: root
    property real value: 0
    property string icon: ""
    property bool showValue: true
    signal moved(real v)

    implicitHeight: 48
    readonly property real fillWidth: Math.max(height, width * Math.min(1, value))

    function emitAt(x) { root.moved(Math.max(0, Math.min(1, x / width))) }

    Rectangle {
        anchors.fill: parent
        radius: Theme.r(16)
        color: Theme.surfaceContainerHighest
    }
    Rectangle {
        width: root.fillWidth
        height: parent.height
        radius: Theme.r(16)
        color: Theme.primary
        Behavior on width {
            enabled: !mouse.pressed
            NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
    }
    MaterialIcon {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        fill: 1
        color: Theme.colOnPrimary
    }
    StyledText {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        visible: root.showValue
        text: Math.round(root.value * 100) + "%"
        color: root.fillWidth > root.width - 56 ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: m => root.emitAt(m.x)
        onPositionChanged: m => { if (pressed) root.emitAt(m.x) }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
