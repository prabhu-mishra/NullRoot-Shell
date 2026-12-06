import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// A pill at the bottom while you dictate: listening → writing → what it typed.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-dictation"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true }
    margins { bottom: 40 }
    implicitWidth: 460
    implicitHeight: 64
    color: "transparent"
    readonly property bool on: Dictation.state !== "idle"
    visible: on || pill.opacity > 0
    mask: Region { item: pill }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: 52
        width: Math.min(parent.width, row.implicitWidth + 36)
        radius: height / 2
        color: Dictation.state === "listening" ? Theme.primaryContainer : Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        opacity: win.on ? 1 : 0
        scale: win.on ? 1 : 0.85
        Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
        Behavior on scale { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutBack } }
        Behavior on width { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.dur(200) } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 12
            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: Dictation.state === "done" ? "check" : Dictation.state === "setup" ? "download" : "mic"
                fill: 1
                color: Dictation.state === "listening" ? Theme.colOnPrimaryContainer : Theme.primary
                SequentialAnimation on scale {
                    running: Dictation.state === "listening"; loops: Animation.Infinite
                    NumberAnimation { to: 1.2; duration: 500; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
                }
            }
            WavyProgress {
                visible: Dictation.state === "listening" || Dictation.state === "working"
                anchors.verticalCenter: parent.verticalCenter
                width: 90; height: 14
                indeterminate: true
                color: Dictation.state === "listening" ? Theme.colOnPrimaryContainer : Theme.primary
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 320)
                elide: Text.ElideRight
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: Dictation.state === "listening" ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                text: Dictation.state === "listening" ? "Listening… let go to type"
                    : Dictation.state === "working" ? "Writing…"
                    : Dictation.state === "setup" ? "Set up dictation in Settings → Keyboard"
                    : Dictation.state === "done" ? "“" + Dictation.text + "”" : ""
            }
        }
        MouseArea { anchors.fill: parent; enabled: Dictation.state === "setup"; onClicked: { Dictation.setup(); Dictation.state = "idle" } }
    }
}
