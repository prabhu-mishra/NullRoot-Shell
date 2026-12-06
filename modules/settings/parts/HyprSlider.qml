import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Slider for a live Hyprland option; applied when you let go.
SettingRow {
    id: root
    property string option: ""
    property real stepSize: HyprOpts.options[option]?.type === "int" ? 1 : 0.01
    property var format: v => HyprOpts.options[option]?.type === "int" ? Math.round(v) + (unit ? " " + unit : "") : v.toFixed(2)
    property string unit: ""
    wide: true
    changed: HyprOpts.isOverridden(option)

    Item {
        width: parent.width
        height: 40
        ValueSlider {
            id: s
            width: parent.width - 64
            from: HyprOpts.options[root.option]?.min ?? 0
            to: HyprOpts.options[root.option]?.max ?? 1
            stepSize: root.stepSize
            format: root.format
            value: Number(HyprOpts.value(root.option, 0))
            onCommitted: v => HyprOpts.set(root.option, v)
        }
        StyledText {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 56
            horizontalAlignment: Text.AlignRight
            text: root.format(s.shown)
            font.pixelSize: 14; font.weight: Font.DemiBold
            color: Theme.primary
        }
    }
}
