import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../../config"
import "../../../components"
import "../../../services"

// Wi-Fi · Bluetooth · volume · mic · battery. Click opens the control centre,
// scroll changes the volume.
Island {
    id: root
    interactive: true
    padding: 10
    spacing: 9
    // left click: control centre; right click: straight to the sound mixer
    onClicked: m => {
        if (m.button === Qt.RightButton) { Ui.ccPage = "sound"; Ui.open("cc") }
        else Ui.toggle("cc")
    }
    onWheel: w => {
        if (!sink?.audio) return
        sink.audio.volume = Math.max(0, Math.min(Audio.maxVolume, sink.audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
    }

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property bool btConnected: Bluetooth.devices.values.some(d => d.connected)
    readonly property var dev: UPower.displayDevice
    readonly property int pct: dev.energyCapacity > 0 ? Math.round(dev.energy / dev.energyCapacity * 100) : 0
    readonly property bool charging: dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged

    PwObjectTracker { objects: [root.sink, root.source] }

    // Developer mode is on (services/Modes.qml)
    MaterialIcon {
        visible: Modes.dev
        text: "code"
        fill: 1; size: 17
        color: Theme.tertiary
    }
    MaterialIcon {
        text: Net.icon
        fill: 1; size: 17
        color: Net.kind === "none" ? Theme.outline : Theme.colOnSurface
    }
    MaterialIcon {
        visible: root.bt?.enabled ?? false
        text: root.btConnected ? "bluetooth_connected" : "bluetooth"
        fill: 1; size: 17
        color: root.btConnected ? Theme.primary : Theme.colOnSurface
    }
    Grid {
        rows: 1
        spacing: 2
        verticalItemAlignment: Grid.AlignVCenter
        MaterialIcon {
                text: root.muted || root.volume === 0 ? "volume_off" : root.volume < 0.5 ? "volume_down" : "volume_up"
            fill: 1; size: 17
            color: root.muted ? Theme.errorColor : Theme.colOnSurface
        }
        StyledText {
                visible: !Theme.barVertical
            text: Math.round(root.volume * 100)
            font.pixelSize: 12
        }
    }
    MaterialIcon {
        visible: root.source?.audio?.muted ?? false
        text: "mic_off"
        fill: 1; size: 17
        color: Theme.errorColor
    }
    // Battery number badge
    Rectangle {
        visible: root.dev.isLaptopBattery && root.dev.ready
        height: 18
        width: batRow.implicitWidth + 12
        radius: Theme.barR(9)
        // on a side bar the bolt doesn't fit: charging shows as the tertiary colour instead
        color: root.pct <= 15 && !root.charging ? Theme.errorColor : (root.charging && Theme.barVertical ? Theme.tertiary : Theme.primary)
        Grid {
            id: batRow
            rows: 1
            verticalItemAlignment: Grid.AlignVCenter
            anchors.centerIn: parent
            spacing: 1
            MaterialIcon {
                        visible: root.charging && !Theme.barVertical
                text: "bolt"; fill: 1; size: 12
                color: Theme.colOnPrimary
            }
            StyledText {
                        text: root.pct
                font.pixelSize: 11
                font.weight: Font.Bold
                color: root.pct <= 15 && !root.charging ? Theme.colOnError : (root.charging && Theme.barVertical ? Theme.colOnTertiary : Theme.colOnPrimary)
            }
        }
    }
}
