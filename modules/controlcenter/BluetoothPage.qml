import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io
import "../../config"
import "../../components"

// Bluetooth devices: paired ones first, tap to connect or pair.
Item {
    id: root
    signal back()
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var devices: (adapter?.devices.values ?? []).slice().sort((a, b) =>
        (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""))
        .filter(d => d.paired || (d.name && d.name !== d.address.replace(/:/g, "-")))

    property bool scanning: false          // only stop a scan we started
    function scan(want) {
        if (!adapter) return
        scanning = want
        if (want) {
            adapter.pairable = true                // bluez starts with pairing off
            adapter.discovering = true
            // bluetoothctl sets a discovery filter first; without it some
            // adapters (Intel) find nothing. Rerun while the page is open.
            finder.running = false
            finder.running = true
        } else {
            finder.running = false
            adapter.discovering = false
        }
    }
    Process {
        id: finder
        command: ["bluetoothctl", "--timeout", "20", "scan", "on"]
    }
    Timer {
        interval: 21000; repeat: true
        running: root.scanning && root.visible
        onTriggered: if (!finder.running) finder.running = true
    }
    onVisibleChanged: scan(visible && on)
    onOnChanged: if (visible) scan(on)

    function iconFor(d) {
        const i = d.icon || ""
        return i.includes("headset") || i.includes("headphone") ? "headphones"
             : i.includes("audio") ? "speaker" : i.includes("phone") ? "smartphone"
             : i.includes("mouse") ? "mouse" : i.includes("keyboard") ? "keyboard"
             : i.includes("computer") ? "computer" : i.includes("joystick") || i.includes("gaming") ? "sports_esports"
             : "bluetooth"
    }

    PageHeader {
        id: header
        width: parent.width
        title: "Bluetooth"
        checked: root.on
        busy: root.adapter?.discovering ?? false
        onBack: root.back()
        onToggled: on => { if (root.adapter) root.adapter.enabled = on }
        onRefresh: { root.scan(false); root.scan(true) }
    }

    ListView {
        id: list
        anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8 }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.on ? root.devices : []
        delegate: ListRow {
            required property var modelData
            width: ListView.view.width
            icon: root.iconFor(modelData)
            title: modelData.name || modelData.address
            sub: modelData.pairing ? "Pairing…"
               : modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
               : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
               : modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
               : modelData.paired ? "Paired" : "Tap to pair"
            active: modelData.connected
            busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                  || modelData.state === BluetoothDeviceState.Disconnecting
            trailing: modelData.paired ? "delete" : ""
            onTrailingClicked: modelData.forget()
            onClicked: {
                if (modelData.connected) modelData.disconnect()
                else if (modelData.paired) modelData.connect()
                else { modelData.trusted = true; modelData.pair() }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        visible: list.count === 0
        spacing: 8
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: !root.adapter ? "bluetooth_disabled" : root.on ? "bluetooth_searching" : "bluetooth_disabled"; size: 40; color: Theme.outline }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: !root.adapter ? "No Bluetooth adapter" : !root.on ? "Bluetooth is off" : "Looking for devices…"
            color: Theme.colOnSurfaceVariant
        }
    }
}
