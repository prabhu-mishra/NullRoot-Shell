import QtQuick
import Quickshell
import Quickshell.Io
import "../../config"
import "../../components"
import "../../services"
import "../parts"

Page {
    title: "Control centre"
    sub: "Pick what the control centre shows, and which quick toggles in what order (or press the pencil in the control centre and drag them). Open it with SUPER + A or by clicking the clock."

    SettingGroup {
        SwitchRow { key: "ccMedia";         icon: "music_note";    title: "Music and tall sliders"; sub: "Off: plain volume and brightness sliders" }
        SwitchRow { key: "ccGauges";        icon: "monitoring";    title: "System gauges";          sub: "CPU, memory, disk and battery" }
        SwitchRow { key: "ccNotifications"; icon: "notifications"; title: "Notification history";   sub: "The column on the right" }
    }
    SettingGroup {
        title: "Quick toggles"
        // shown ones in their order, then the hidden ones
        Repeater {
            model: QuickToggles.order.map(id => QuickToggles.info(id)).concat(QuickToggles.hidden)
            SettingRow {
                id: trow
                required property var modelData
                required property int index
                readonly property bool shown: QuickToggles.order.includes(modelData.id)
                icon: modelData.icon
                title: modelData.name
                sub: shown ? "Position " + (index + 1) : "Hidden"
                Row {
                    spacing: 4
                    IconButton { visible: trow.shown; size: 34; icon: "arrow_upward"; enabled_: trow.index > 0; onClicked: QuickToggles.move(trow.modelData.id, trow.index - 1) }
                    IconButton { visible: trow.shown; size: 34; icon: "arrow_downward"; enabled_: trow.index < QuickToggles.order.length - 1; onClicked: QuickToggles.move(trow.modelData.id, trow.index + 1) }
                    M3Switch { anchors.verticalCenter: parent.verticalCenter; checked: trow.shown; onToggled: on => QuickToggles.setShown(trow.modelData.id, on) }
                }
            }
        }
    }
    Row {
        spacing: 8
        Chip { icon: "restart_alt"; text: "Reset toggles"; onClicked: QuickToggles.reset() }
        Chip { icon: "open_in_new"; text: "Open the control centre"; filled: true; onClicked: { Ui.settingsOpen = false; Ui.open("cc") } }
    }
}
