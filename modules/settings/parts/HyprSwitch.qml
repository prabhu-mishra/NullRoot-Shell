import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Switch for a live Hyprland option (see services/HyprOpts.qml).
SettingRow {
    id: root
    property string option: ""
    readonly property bool checked: !!HyprOpts.value(option, false)
    clickable: true
    changed: HyprOpts.isOverridden(option)
    onClicked: HyprOpts.set(option, !checked)
    M3Switch { checked: root.checked; onToggled: on => HyprOpts.set(root.option, on) }
}
