import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../config"
import "../../components"
import "../../services"

// Wi-Fi · Bluetooth · volume · mic · battery. Click opens the control centre,
// scroll changes the volume.
Island {
    id: root
    interactive: true
    padding: 10
    spacing: 9
    onClicked: Ui.toggle("cc")
    onWheel: w => {
        if (!sink?.audio) return
        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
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

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: Net.icon
        fill: 1; size: 17
        color: Net.kind === "none" ? Theme.outline : Theme.colOnSurface
    }
    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.bt?.enabled ?? false
        text: root.btConnected ? "bluetooth_connected" : "bluetooth"
        fill: 1; size: 17
        color: root.btConnected ? Theme.primary : Theme.colOnSurface
    }
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.muted || root.volume === 0 ? "volume_off" : root.volume < 0.5 ? "volume_down" : "volume_up"
            fill: 1; size: 17
            color: root.muted ? Theme.errorColor : Theme.colOnSurface
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.volume * 100)
            font.pixelSize: 12
        }
    }
    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.source?.audio?.muted ?? false
        text: "mic_off"
        fill: 1; size: 17
        color: Theme.errorColor
    }
    // Battery number badge
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.dev.isLaptopBattery && root.dev.ready
        height: 18
        width: batRow.implicitWidth + 12
        radius: Theme.r(6)
        color: root.pct <= 15 && !root.charging ? Theme.errorColor : Theme.primary
        Row {
            id: batRow
            anchors.centerIn: parent
            spacing: 1
            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.charging
                text: "bolt"; fill: 1; size: 12
                color: Theme.colOnPrimary
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.pct
                font.pixelSize: 11
                font.weight: Font.Bold
                color: root.pct <= 15 && !root.charging ? Theme.colOnError : Theme.colOnPrimary
            }
        }
    }
}
