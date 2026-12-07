import QtQuick
import "../config"

// M3 Expressive slider: thick rounded track, filled part carries the icon.
// Click, drag or scroll. Emits moved(v) — the owner decides what to set.
Item {
    id: root
    property real value: 0
    property string icon: ""
    property bool showValue: true
    property bool iconClickable: false     // icon is a button (mute): emits iconClicked
    property bool muted: false             // greys the fill
    property color accent: Theme.primary
    property color onAccent: Theme.colOnPrimary
    property real max: 1                    // past 1 (volume boost): a mark shows where 100% is
    signal moved(real v)
    signal iconClicked()

    implicitHeight: 48
    readonly property real fillWidth: Math.max(height, width * Math.min(1, value / max))

    function emitAt(x) { root.moved(Math.max(0, Math.min(1, x / width)) * max) }

    Rectangle {
        anchors.fill: parent
        radius: Theme.r(16)
        color: Theme.surfaceContainerHighest
    }
    Rectangle {
        width: root.fillWidth
        height: parent.height
        radius: Theme.r(16)
        color: root.muted ? Theme.outline : root.accent
        Behavior on color { ColorAnimation { duration: Theme.durShort } }
        Behavior on width {
            enabled: !mouse.pressed
            NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
    }
    // where 100% is, when the slider goes past it
    Rectangle {
        visible: root.max > 1
        x: root.width / root.max - 1
        width: 2; height: parent.height * 0.5
        anchors.verticalCenter: parent.verticalCenter
        radius: 1
        color: root.fillWidth > x ? root.onAccent : Theme.outline
        opacity: 0.6
    }
    MaterialIcon {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        fill: 1
        color: root.muted ? Theme.surface : root.onAccent
    }
    StyledText {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        visible: root.showValue
        text: Math.round(root.value * 100) + "%"
        color: root.fillWidth > root.width - 56 ? root.onAccent : Theme.colOnSurfaceVariant
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: m => { if (!root.iconClickable || m.x > 46) root.emitAt(m.x) }
        onClicked: m => { if (root.iconClickable && m.x <= 46) root.iconClicked() }
        onPositionChanged: m => { if (pressed) root.emitAt(m.x) }
        onWheel: w => root.moved(Math.max(0, Math.min(root.max, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
