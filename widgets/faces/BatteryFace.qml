import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import "../../config"
import "../../components"
import "../../services"

// Big battery ring with charge, state and time left.
Card {
    id: root
    padding: 16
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
        spacing: 16
        Item {
            width: 110; height: 110
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.surfaceContainerHighest; strokeWidth: 12
                    fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 55; centerY: 55; radiusX: 47; radiusY: 47; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: root.accent; strokeWidth: 12
                    fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 55; centerY: 55; radiusX: 47; radiusY: 47; startAngle: -90; sweepAngle: Math.max(0.1, 360 * root.level) }
                }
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
}
