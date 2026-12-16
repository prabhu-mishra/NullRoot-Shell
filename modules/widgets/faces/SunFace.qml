import QtQuick
import QtQuick.Shapes
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// arc: the sun travels along today's arc from sunrise to sunset (the moon
// below it at night) · times: sunrise, sunset and day length.
Card {
    id: root
    property string style: "arc"
    padding: 18
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property real rise: Weather.sunrise
    readonly property real set: Weather.sunset
    readonly property bool known: rise > 0 && set > rise
    readonly property real t: known ? (clock.date.getTime() - rise) / (set - rise) : 0.5
    readonly property bool day: t >= 0 && t <= 1
    function hm(ms) { return Fmt.time(new Date(ms)) }
    function len() { const m = Math.round((set - rise) / 60000); return Math.floor(m / 60) + "h " + (m % 60) + "m" }
    function until() {
        const now = clock.date.getTime(), target = now < rise ? rise : now < set ? set : rise + 86400000
        const m = Math.max(0, Math.round((target - now) / 60000))
        return (Math.floor(m / 60) ? Math.floor(m / 60) + "h " : "") + (m % 60) + "m to " + (now >= rise && now < set ? "sunset" : "sunrise")
    }

    Loader { sourceComponent: !root.known ? noneC : root.style === "times" ? timesC : arcC }
    Component { id: noneC; StyledText { text: "Pick your place in Settings → Language & region\nto see sunrise and sunset"; color: Theme.colOnSurfaceVariant; font.pixelSize: 13 } }

    Component {
        id: arcC
        Column {
            spacing: 4
            Item {
                id: sky
                width: 260; height: 120
                readonly property real cx: width / 2
                readonly property real cy: height - 10
                readonly property real rr: 110
                readonly property real a: Math.PI * (1 - Math.max(0, Math.min(1, root.t)))
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.withAlpha(Theme.colOnSurfaceVariant, 0.35); strokeWidth: 2; fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine; dashPattern: [2, 4]
                        PathAngleArc { centerX: sky.cx; centerY: sky.cy; radiusX: sky.rr; radiusY: sky.rr; startAngle: 180; sweepAngle: 180 }
                    }
                    ShapePath {
                        strokeColor: Theme.primary; strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: sky.cx; centerY: sky.cy; radiusX: sky.rr; radiusY: sky.rr; startAngle: 180; sweepAngle: 180 * Math.max(0, Math.min(1, root.t)) }
                    }
                }
                Rectangle { x: 0; y: sky.cy; width: parent.width; height: 2; radius: 1; color: Theme.outlineVariant }
                Item {
                    width: 34; height: 34
                    x: sky.cx + sky.rr * Math.cos(sky.a) - 17
                    y: sky.cy - sky.rr * Math.sin(sky.a) - 17
                    visible: root.day
                    M3Shape { anchors.fill: parent; shape: "sunny"; color: Theme.primary
                        RotationAnimation on rotation { from: 0; to: 360; duration: 20000; loops: Animation.Infinite } }
                }
                MaterialIcon { visible: !root.day; anchors.horizontalCenter: parent.horizontalCenter; y: sky.cy - 60; text: "dark_mode"; fill: 1; size: 32; color: Theme.tertiary }
            }
            Row {
                width: 260
                StyledText { width: 130; text: "↑ " + root.hm(root.rise); font.pixelSize: 13; font.weight: Font.DemiBold }
                StyledText { width: 130; horizontalAlignment: Text.AlignRight; text: root.hm(root.set) + " ↓"; font.pixelSize: 13; font.weight: Font.DemiBold }
            }
            StyledText { width: 260; horizontalAlignment: Text.AlignHCenter; text: root.until(); font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
        }
    }

    Component {
        id: timesC
        Column {
            spacing: 10
            Repeater {
                model: [{ i: "wb_twilight", t: "Sunrise", v: root.hm(root.rise) }, { i: "wb_sunny", t: "Sunset", v: root.hm(root.set) }, { i: "light_mode", t: "Daylight", v: root.len() }]
                Row {
                    required property var modelData
                    spacing: 12
                    Rectangle { width: 36; height: 36; radius: 18; color: Theme.secondaryContainer
                        MaterialIcon { anchors.centerIn: parent; text: modelData.i; size: 20; color: Theme.colOnSecondaryContainer } }
                    StyledText { width: 90; text: modelData.t; font.pixelSize: 13; color: Theme.colOnSurfaceVariant; anchors.verticalCenter: parent.verticalCenter }
                    StyledText { text: modelData.v; font.pixelSize: 16; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            WavyProgress { width: 200; value: Math.max(0, Math.min(1, root.t)); thickness: 4 }
            StyledText { text: root.until(); font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
        }
    }
}
