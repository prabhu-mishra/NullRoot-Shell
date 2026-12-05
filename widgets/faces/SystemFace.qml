import QtQuick
import "../../config"
import "../../components"
import "../../services"

// rings: CPU / RAM / disk gauges · bars: labelled meters.
Card {
    id: root
    property string style: "rings"
    padding: 16

    Loader { sourceComponent: root.style === "bars" ? barsC : ringsC }

    Component {
        id: ringsC
    Row {
        spacing: 14
        CircleGauge { value: SysStats.cpu; icon: "memory"; label: "CPU" }
        CircleGauge { value: SysStats.mem; icon: "memory_alt"; label: "RAM"; accent: Theme.tertiary }
        CircleGauge { value: SysStats.disk; icon: "hard_drive"; label: "Disk"; accent: Theme.secondary }
    }
    }

    Component {
        id: barsC
    Column {
        spacing: 12
        Repeater {
            model: [
                { name: "CPU",  icon: "memory",     v: SysStats.cpu,  sub: Math.round(SysStats.cpu * 100) + "%" },
                { name: "RAM",  icon: "memory_alt", v: SysStats.mem,  sub: SysStats.memText },
                { name: "Disk", icon: "hard_drive", v: SysStats.disk, sub: SysStats.diskText }
            ]
            Column {
                required property var modelData
                spacing: 5
                Row {
                    spacing: 6
                    MaterialIcon { text: modelData.icon; size: 16; fill: 1; color: Theme.primary }
                    StyledText { text: modelData.name; font.weight: Font.DemiBold; width: 150 }
                    StyledText { text: modelData.sub; color: Theme.colOnSurfaceVariant; font.pixelSize: 12; width: 90; horizontalAlignment: Text.AlignRight }
                }
                WavyProgress {
                    width: 268; thickness: 6; amplitude: 2.5
                    trackColor: Theme.surfaceContainerHighest
                    value: modelData.v
                }
            }
        }
    }
    }
}
