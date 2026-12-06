import QtQuick
import "../../../config"
import "../../../components"

// Row with a slider bound to a Config key. `live` writes while dragging.
SettingRow {
    id: root
    property string key: ""
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property real value: key ? Config.o[key] : 0
    property bool live: true
    property var format: v => Math.round(v * 100) + "%"
    signal committed(real v)
    wide: true
    changed: key !== "" && Math.abs(Config.o[key] - Config.defaults[key]) > 1e-6
    onReset: Config.reset(key)

    Item {
        width: parent.width
        height: 40
        ValueSlider {
            id: s
            width: parent.width - 64
            from: root.from; to: root.to; stepSize: root.stepSize
            value: root.value
            format: root.format
            onMoved: v => { if (root.live && root.key) Config.set(root.key, v) }
            onCommitted: v => { if (root.key) Config.set(root.key, v); root.committed(v) }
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
