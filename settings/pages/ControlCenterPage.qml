import QtQuick
import Quickshell
import Quickshell.Io
import "../../config"
import "../../components"
import "../../services"
import "../parts"

Page {
    title: "Control centre"
    sub: "Pick what the control centre shows. Open it with SUPER + A or by clicking the clock."

    SettingGroup {
        SwitchRow { key: "ccMedia";         icon: "music_note";    title: "Music and tall sliders"; sub: "Off: plain volume and brightness sliders" }
        SwitchRow { key: "ccGauges";        icon: "monitoring";    title: "System gauges";          sub: "CPU, memory, disk and battery" }
        SwitchRow { key: "ccNotifications"; icon: "notifications"; title: "Notification history";   sub: "The column on the right" }
    }
    Row {
        spacing: 8
        Chip { icon: "open_in_new"; text: "Open the control centre"; filled: true; onClicked: { Ui.settingsOpen = false; Ui.open("cc") } }
    }
}
