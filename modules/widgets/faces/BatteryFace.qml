import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import "../../../config"
import "../../../components"
import "../../../services"

// Big battery ring with charge, state and time left.
Card {
    id: root
    padding: 16
    property string style: "ring"
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev?.isLaptopBattery ?? false
    readonly property real level: present && dev.energyCapacity > 0 ? dev.energy / dev.energyCapacity : 0
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    readonly property color accent: level < 0.15 && !charging ? Theme.errorColor : charging ? Theme.tertiary : Theme.primary

    function hm(s) {
        if (!s || s <= 0) return ""
        const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60)
        return (h ? h + "h " : "") + m + "m"
    }

    Row {
        visible: root.style === "ring"
        spacing: 16
        Item {
            width: 110; height: 110
            WavyCircle {
                anchors.fill: parent
                thickness: 10; amplitude: 2.5
                color: root.accent
                value: root.level
                    wavy: root.charging
            }
            StyledText {
                anchors.centerIn: parent
                text: root.present ? Math.round(root.level * 100) + "%" : "–"
                font.pixelSize: 24; font.weight: Font.Bold
                color: root.accent
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            MaterialIcon {
                text: !root.present ? "power" : root.charging ? "battery_charging_full" : "battery_full"
                fill: 1; size: 28; color: root.accent
            }
            StyledText {
                text: !root.present ? "No battery" : root.charging ? "Charging"
                    : root.dev.state === UPowerDeviceState.FullyCharged ? "Full" : "On battery"
                font.pixelSize: 15; font.weight: Font.DemiBold
            }
            StyledText {
                visible: text !== ""
                text: !root.present ? "" : root.charging ? (root.hm(root.dev.timeToFull) ? root.hm(root.dev.timeToFull) + " to full" : "")
                    : (root.hm(root.dev.timeToEmpty) ? root.hm(root.dev.timeToEmpty) + " left" : "")
                color: Theme.colOnSurfaceVariant
            }
            StyledText {
                visible: Battery.present && Battery.energyDesign > 0
                text: "Health " + Math.round(Battery.health * 100) + "%"
                      + (Battery.limitSupported && Battery.limit < 100 ? " · limit " + Battery.limit + "%" : "")
                font.pixelSize: 12
                color: Theme.colOnSurfaceVariant
            }
        }
    }

    // bar: a wide wavy bar, plus your phone's battery when it's connected
    Column {
        visible: root.style === "bar"
        width: 300
        spacing: 10
        Row {
            spacing: 8
            MaterialIcon { text: root.charging ? "battery_charging_full" : "battery_full"; fill: 1; size: 22; color: root.accent }
            StyledText { text: root.present ? Math.round(root.level * 100) + "%" : "No battery"; font.pixelSize: 22; font.weight: Font.Black; color: root.accent }
            StyledText {
                anchors.baseline: parent.children[1].baseline
                text: !root.present ? "" : root.charging ? (root.hm(root.dev.timeToFull) ? root.hm(root.dev.timeToFull) + " to full" : "Charging")
                    : (root.hm(root.dev.timeToEmpty) ? root.hm(root.dev.timeToEmpty) + " left" : "")
                font.pixelSize: 12; color: Theme.colOnSurfaceVariant
            }
        }
        WavyProgress { width: 300; thickness: 10; amplitude: 3; wavelength: 34; value: root.level; wavy: root.charging; color: root.accent }
        Repeater {
            model: Phones.connected.filter(d => d.battery >= 0)
            Row {
                required property var modelData
                spacing: 8
                MaterialIcon { text: Phones.icon(modelData); size: 18; color: Theme.tertiary; anchors.verticalCenter: parent.verticalCenter }
                StyledText { width: 90; text: modelData.name; elide: Text.ElideRight; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                WavyProgress { width: 150; thickness: 5; amplitude: 1.5; anchors.verticalCenter: parent.verticalCenter; value: modelData.battery / 100; wavy: modelData.charging; color: Theme.tertiary }
                StyledText { text: modelData.battery + "%"; font.pixelSize: 12; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
