import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// rings: CPU and GPU temperature · detail: also fans, GPU load and power,
// and the power profile (quiet / balanced / performance).
Card {
    id: root
    property string style: "rings"
    padding: 16
    readonly property var th: WidgetData.thermal
    function tint(t) { return t >= 85 ? Theme.errorColor : t >= 70 ? Theme.tertiary : Theme.primary }

    component Temp: Column {
        property string name
        property var value
        spacing: 4
        Item {
            width: 92; height: 92
            WavyCircle {
                anchors.fill: parent; thickness: 8; amplitude: 2
                value: (parent.parent.value ?? 0) / 100
                wavy: (parent.parent.value ?? 0) >= 70
                color: root.tint(parent.parent.value ?? 0)
            }
            Column {
                anchors.centerIn: parent
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.parent.value != null ? Math.round(parent.parent.parent.value) + "°" : "–"; font.pixelSize: 22; font.weight: Font.Black; color: root.tint(parent.parent.parent.value ?? 0) }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.parent.name; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
            }
        }
    }

    Column {
        spacing: 12
        Row {
            spacing: 16
            Temp { name: "CPU"; value: root.th.cpu }
            Temp { visible: !!root.th.gpu; name: "GPU"; value: root.th.gpu?.temp }
            Column {
                visible: root.style === "detail"
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Repeater {
                    model: [
                        { i: "mode_fan", t: (root.th.fans ?? []).length ? root.th.fans.join(" · ") + " rpm" : "" },
                        { i: "speed", t: root.th.gpu?.load != null ? "GPU " + Math.round(root.th.gpu.load) + "%" : "" },
                        { i: "bolt", t: root.th.gpu?.power != null ? Math.round(root.th.gpu.power) + " W" : "" }
                    ].filter(x => x.t !== "")
                    Row { required property var modelData; spacing: 6
                        MaterialIcon { text: modelData.i; size: 16; color: Theme.colOnSurfaceVariant }
                        StyledText { text: modelData.t; font.pixelSize: 12 } }
                }
            }
        }
        Row {
            visible: root.style === "detail" && (root.th.profiles ?? []).length > 0
            spacing: 6
            Repeater {
                model: root.th.profiles ?? []
                Chip {
                    required property string modelData
                    size: 30
                    icon: modelData.includes("perf") ? "rocket_launch" : modelData.includes("quiet") || modelData.includes("saver") || modelData.includes("low") ? "eco" : "balance"
                    text: modelData.replace("power-saver", "saver").replace(/^./, c => c.toUpperCase())
                    selected: root.th.profile === modelData
                    onClicked: WidgetData.setProfile(modelData)
                }
            }
        }
    }
}
