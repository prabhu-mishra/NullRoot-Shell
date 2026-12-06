import QtQuick
import Quickshell
import Quickshell.Wayland
import "../config"
import "../components"
import "../services"

// Screensaver: after a few idle minutes (Settings → Battery) every screen
// goes dark with big expressive shapes slowly drifting and morphing in your
// colours, and a clock that wanders so nothing burns in. Any key or mouse
// move brings the desktop back.
Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        visible: Idle.saver || fade.running
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "nullroot-screensaver"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        // jump into place first, drift slowly after that
        property bool settled: false
        onVisibleChanged: { settled = false; if (visible) settle.restart() }
        Timer { id: settle; interval: 300; onTriggered: win.settled = true }

        Rectangle {
            id: dark
            anchors.fill: parent
            color: "black"
            opacity: Idle.saver ? 1 : 0
            Behavior on opacity { NumberAnimation { id: fade; duration: Idle.saver ? 1800 : 350; easing.type: Easing.InOutQuad } }
            clip: true

            // drifting shapes
            Repeater {
                model: 7
                M3Shape {
                    id: blob
                    required property int index
                    readonly property var pool: ["cookie9", "softburst", "clover4", "sunny", "cookie6", "pentagon", "pill", "cookie12", "oval"]
                    readonly property var tints: [Theme.primary, Theme.tertiary, Theme.secondary, Theme.primaryContainer, Theme.tertiaryContainer]
                    width: 140 + (index * 53) % 220; height: width
                    color: Theme.withAlpha(tints[index % tints.length], 0.55)
                    shape: pool[index % pool.length]
                    property real px: Math.random(); property real py: Math.random()
                    x: px * (dark.width - width); y: py * (dark.height - height)
                    rotation: 0
                    Behavior on x { enabled: win.settled; NumberAnimation { duration: 14000; easing.type: Easing.InOutSine } }
                    Behavior on y { enabled: win.settled; NumberAnimation { duration: 14000; easing.type: Easing.InOutSine } }
                    RotationAnimation on rotation { running: Idle.saver; from: blob.index % 2 ? 0 : 360; to: blob.index % 2 ? 360 : 0; duration: 40000 + blob.index * 7000; loops: Animation.Infinite }
                    Timer {
                        running: Idle.saver; repeat: true; triggeredOnStart: true
                        interval: 9000 + blob.index * 1300
                        onTriggered: {
                            blob.px = Math.random(); blob.py = Math.random()
                            blob.shape = blob.pool[Math.floor(Math.random() * blob.pool.length)]
                        }
                    }
                }
            }

            // wandering clock
            Column {
                id: clock
                property real fx: 0.5; property real fy: 0.45
                x: fx * (dark.width - width); y: fy * (dark.height - height)
                Behavior on x { enabled: win.settled; NumberAnimation { duration: 20000; easing.type: Easing.InOutSine } }
                Behavior on y { enabled: win.settled; NumberAnimation { duration: 20000; easing.type: Easing.InOutSine } }
                spacing: 4
                Timer {
                    running: Idle.saver; repeat: true; interval: 20000
                    onTriggered: { clock.fx = 0.15 + Math.random() * 0.7; clock.fy = 0.15 + Math.random() * 0.7 }
                }
                SystemClock { id: sys; precision: SystemClock.Minutes }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(sys.date, Config.o.clock24h ? "HH:mm" : "h:mm")
                    font.pixelSize: 128; font.weight: Font.Black
                    color: Theme.withAlpha(Theme.colOnSurface, 0.9)
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(sys.date, "dddd, d MMMM")
                    font.pixelSize: 22; font.weight: Font.Medium
                    color: Theme.withAlpha(Theme.colOnSurfaceVariant, 0.8)
                }
            }
        }
    }
}
