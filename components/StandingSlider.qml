import QtQuick
import "../config"

// Tall M3 Expressive slider: fills from the bottom, icon sits in the fill.
// Click, drag or scroll. Emits moved(v).
Item {
    id: root
    property real value: 0
    property string icon: ""
    property color accent: Theme.primary
    property color onAccent: Theme.colOnPrimary
    property real max: 1                    // past 1 (volume boost): a mark shows where 100% is
    signal moved(real v)
    signal iconClicked()

    implicitWidth: 64
    implicitHeight: 160
    readonly property real fillHeight: Math.max(width, height * Math.min(1, value / max))
    function emitAt(y) { root.moved(Math.max(0, Math.min(1, 1 - y / height)) * max) }

    Rectangle { anchors.fill: parent; radius: Theme.r(22); color: Theme.surfaceContainerHighest }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: root.fillHeight
        radius: Theme.r(22)
        color: root.accent
        Behavior on height {
            enabled: !mouse.pressed
            NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
    }
    // where 100% is, when the slider goes past it
    Rectangle {
        visible: root.max > 1
        y: root.height - root.height / root.max - 1
        width: parent.width * 0.5; height: 2
        anchors.horizontalCenter: parent.horizontalCenter
        radius: 1
        color: root.fillHeight > root.height - y ? root.onAccent : Theme.outline
        opacity: 0.6
    }
    StyledText {
        anchors { top: parent.top; topMargin: 12; horizontalCenter: parent.horizontalCenter }
        text: Math.round(root.value * 100)
        font.pixelSize: 13; font.weight: Font.DemiBold
        color: root.fillHeight > root.height - 34 ? root.onAccent : Theme.colOnSurfaceVariant
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: m => { if (m.y < root.height - 50) root.emitAt(m.y) }
        onPositionChanged: m => { if (pressed) root.emitAt(m.y) }
        onClicked: m => { if (m.y >= root.height - 50) root.iconClicked() }
        onWheel: w => root.moved(Math.max(0, Math.min(root.max, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
    MaterialIcon {
        anchors { bottom: parent.bottom; bottomMargin: 16; horizontalCenter: parent.horizontalCenter }
        text: root.icon
        fill: 1; size: 24
        color: root.onAccent
    }
}
