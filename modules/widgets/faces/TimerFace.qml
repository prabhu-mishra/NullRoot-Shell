import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// The same timer as Momo's (Momo can start it too: "25 min focus").
// ring: a countdown ring with presets · cookie: focus rounds on a cookie shape.
Card {
    id: root
    property string style: "ring"
    padding: 18
    readonly property bool idle: MomoTimer.mode === ""

    Row {
        spacing: 18
        Item {
            width: 140; height: 140
            M3Shape {
                visible: root.style === "cookie"
                anchors.fill: parent
                shape: "cookie12"
                color: MomoTimer.phase === "focus" || root.idle ? Theme.primaryContainer : Theme.tertiaryContainer
                rotation: MomoTimer.progress * 360
                Behavior on rotation { NumberAnimation { duration: 900 } }
            }
            WavyCircle {
                anchors.fill: parent
                anchors.margins: root.style === "cookie" ? 14 : 0
                thickness: root.style === "cookie" ? 6 : 10
                value: root.idle ? 0 : MomoTimer.mode === "stopwatch" ? (MomoTimer.value % 60000) / 60000 : 1 - MomoTimer.progress
                wavy: MomoTimer.running
                color: MomoTimer.phase === "short" || MomoTimer.phase === "long" ? Theme.tertiary : Theme.primary
            }
            Column {
                anchors.centerIn: parent
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: root.idle ? "0:00" : MomoTimer.text; font.pixelSize: 28; font.weight: Font.Black; font.features: { "tnum": 1 } }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: root.idle ? "Timer" : MomoTimer.label; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            // focus rounds as dots
            Row {
                visible: MomoTimer.mode === "focus"
                spacing: 6
                Repeater {
                    model: 4
                    Rectangle { required property int index; width: 10; height: 10; radius: 5
                        color: index < (MomoTimer.round % 4) ? Theme.primary : Theme.surfaceContainerHighest }
                }
            }
            Flow {
                visible: root.idle
                width: 170; spacing: 6
                Repeater {
                    model: [{ t: "5 min", m: 5 }, { t: "10 min", m: 10 }, { t: "25 min", m: 25 }, { t: "1 hour", m: 60 }]
                    Chip { required property var modelData; size: 30; text: modelData.t; onClicked: MomoTimer.countdown(modelData.m) }
                }
                Chip { size: 30; icon: "psychiatry"; text: "Focus"; filled: true; onClicked: MomoTimer.focus(0) }
                Chip { size: 30; icon: "timer"; text: "Stopwatch"; onClicked: MomoTimer.stopwatch() }
            }
            Row {
                visible: !root.idle
                spacing: 6
                IconButton { size: 40; style: "filled"; icon: MomoTimer.running ? "pause" : "play_arrow"; onClicked: MomoTimer.toggle() }
                IconButton { size: 40; style: "tonal"; icon: "add"; visible: MomoTimer.mode !== "stopwatch"; onClicked: MomoTimer.addMinutes(1) }
                IconButton { size: 40; style: "tonal"; icon: "skip_next"; visible: MomoTimer.mode === "focus"; onClicked: MomoTimer.skip() }
                IconButton { size: 40; icon: "stop"; onClicked: MomoTimer.stop() }
            }
        }
    }
}
