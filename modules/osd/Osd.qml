import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../../config"
import "../../components"
import "../../services"

// Volume / brightness popup at the bottom of the screen.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-osd"
    anchors { bottom: true }
    margins { bottom: 32 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 320
    implicitHeight: 64
    color: "transparent"
    visible: spring.shown && !LockState.locked
    mask: Region {}           // never steals clicks

    property string kind: "volume"
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real level: kind === "volume" ? (sink?.audio?.volume ?? 0) : Brightness.value
    property bool armed: false

    PwObjectTracker { objects: [win.sink] }
    Timer { interval: 1500; running: true; onTriggered: win.armed = true }   // no OSD at login
    Timer { id: hideTimer; interval: 1400; onTriggered: spring.open = false }

    function show(k) {
        if (!armed || Ui.panel === "cc") return
        if (Config.o.dynIsland && !Theme.barVertical) return     // the dynamic island shows it
        kind = k
        spring.open = true
        hideTimer.restart()
    }

    Connections {
        target: win.sink?.audio ?? null
        function onVolumeChanged() { win.show("volume") }
        function onMutedChanged() { win.show("volume") }
    }
    Connections {
        target: Brightness
        function onChanged() { win.show("brightness") }
    }

    Springy { id: spring }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: parent.height
        y: (1 - spring.value) * 40
        scale: 0.85 + 0.15 * spring.value
        opacity: Math.min(1, spring.value * 1.5)
        radius: height / 2
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)

        Row {
            anchors.centerIn: parent
            spacing: 14
            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                size: 24
                fill: 1
                color: win.kind === "volume" && win.muted ? Theme.errorColor : Theme.primary
                text: win.kind === "brightness"
                      ? (win.level < 0.34 ? "brightness_low" : win.level < 0.67 ? "brightness_medium" : "brightness_high")
                      : win.muted || win.level === 0 ? "volume_off"
                      : win.level < 0.5 ? "volume_down" : "volume_up"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 190; height: 8; radius: Theme.r(4)
                color: Theme.surfaceContainerHighest
                Rectangle {
                    width: Math.max(8, parent.width * Math.min(1, win.level))
                    height: parent.height; radius: Theme.r(4)
                    color: win.kind === "volume" && win.muted ? Theme.outline : Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutBack } }
                }
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                text: Math.round(win.level * 100)
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
        }
    }
}
