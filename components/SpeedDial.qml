import QtQuick
import QtQuick.Shapes
import "../config"

// Speedometer: 270° arc on a log scale (1 … 1000 Mbps), big number in the
// middle, ticks at 1, 10, 50, 100, 500, 1000.
Item {
    id: root
    property real value: 0               // Mbps
    property string label: ""
    property string icon: ""
    property color accent: Theme.primary
    property bool active: false          // measuring right now: the arc glows
    readonly property real maxMbps: 1000
    function frac(v) { return Math.max(0, Math.min(1, Math.log10(1 + v) / Math.log10(1 + maxMbps))) }
    property real shown: frac(value)
    Behavior on shown { NumberAnimation { duration: Theme.dur(450); easing.type: Easing.OutCubic } }

    implicitWidth: 172
    implicitHeight: 172
    readonly property real cx: width / 2
    readonly property real rad: width / 2 - 12

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.surfaceContainerHighest
            strokeWidth: 14; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.cx; centerY: root.cx; radiusX: root.rad; radiusY: root.rad; startAngle: 135; sweepAngle: 270 }
        }
        ShapePath {
            strokeColor: root.accent
            strokeWidth: 14; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.cx; centerY: root.cx; radiusX: root.rad; radiusY: root.rad; startAngle: 135; sweepAngle: Math.max(0.1, 270 * root.shown) }
        }
    }
    // soft glow on the arc while it measures
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: root.active ? 0.35 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
        ShapePath {
            strokeColor: root.accent
            strokeWidth: 26; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.cx; centerY: root.cx; radiusX: root.rad; radiusY: root.rad; startAngle: 135; sweepAngle: Math.max(0.1, 270 * root.shown) }
        }
        SequentialAnimation on opacity {
            running: root.active; loops: Animation.Infinite
            NumberAnimation { to: 0.15; duration: 600 } NumberAnimation { to: 0.4; duration: 600 }
        }
    }
    // scale ticks
    Repeater {
        model: [1, 10, 50, 100, 500, 1000]
        StyledText {
            required property real modelData
            readonly property real a: (135 + 270 * root.frac(modelData)) * Math.PI / 180
            readonly property real r: root.rad - 22
            x: root.cx + Math.cos(a) * r - width / 2
            y: root.cx + Math.sin(a) * r - height / 2
            text: modelData >= 1000 ? "1G" : modelData
            font.pixelSize: 9; font.weight: Font.Normal
            color: Theme.colOnSurfaceVariant
            opacity: 0.8
        }
    }
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 6
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.value >= 100 ? Math.round(root.value) : root.value.toFixed(1)
            font.pixelSize: 30; font.weight: Font.Bold
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Mbps"; font.pixelSize: 11; font.weight: Font.Normal
            color: Theme.colOnSurfaceVariant
        }
    }
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
        spacing: 4
        MaterialIcon { text: root.icon; size: 16; color: root.accent; fill: 1 }
        StyledText { text: root.label; font.pixelSize: 12 }
    }
}
