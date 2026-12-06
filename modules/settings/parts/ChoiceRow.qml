import QtQuick
import "../../../config"
import "../../../components"

// Row with a set of chips; one is selected. options: [{ label, value, icon? }]
SettingRow {
    id: root
    property string key: ""
    property var options: []
    property var current: key ? Config.o[key] : undefined
    signal chosen(var value)
    wide: true
    changed: key !== "" && Config.o[key] !== Config.defaults[key]
    onReset: Config.reset(key)

    Flow {
        width: parent.width
        spacing: 8
        Repeater {
            model: root.options
            Chip {
                required property var modelData
                text: modelData.label
                icon: modelData.icon ?? ""
                selected: root.current === modelData.value
                onClicked: { if (root.key) Config.set(root.key, modelData.value); root.chosen(modelData.value) }
            }
        }
    }
}
