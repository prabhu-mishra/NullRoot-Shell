import QtQuick
import "../../../config"
import "../../../components"

// Row with a switch bound to a Config key (or anything, via checked/toggled).
SettingRow {
    id: root
    property string key: ""
    property bool checked: key ? Config.o[key] : false
    signal toggled(bool on)
    clickable: true
    changed: key !== "" && Config.o[key] !== Config.defaults[key]
    onClicked: flip(!checked)
    onReset: Config.reset(key)
    function flip(on) { if (key) Config.set(key, on); root.toggled(on) }
    M3Switch { checked: root.checked; onToggled: on => root.flip(on) }
}
