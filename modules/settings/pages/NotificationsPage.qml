import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Notifications"
    sub: "The messages that pop up."

    SettingGroup {
        SwitchRow {
            icon: "do_not_disturb_on"
            title: "Silent mode"
            find: "Silent mode | do not disturb"
            sub: "No popups; notifications still go to the history. Urgent ones always show."
            checked: Notifs.dnd
            onToggled: on => Notifs.setDnd(on)
        }
        SliderRow {
            key: "popupTimeout"
            icon: "timer"
            title: "Popups stay for"
            from: 2; to: 20; stepSize: 1
            format: v => Math.round(v) + " s"
        }
        ChoiceRow {
            key: "popupPosition"
            icon: "picture_in_picture"
            title: "Popup position"
            options: [
                { label: "Left", value: "left", icon: "align_horizontal_left" },
                { label: "Centre", value: "center", icon: "align_horizontal_center" },
                { label: "Right", value: "right", icon: "align_horizontal_right" }
            ]
        }
    }

    Row {
        spacing: 8
        Chip {
            icon: "send"; text: "Send a test notification"; filled: true
            onClicked: Quickshell.execDetached(["notify-send", "-a", "NullRoot", "-i", "preferences-desktop", "Hello from NullRoot", "This is how your notifications look."])
        }
        Chip { icon: "clear_all"; text: "Clear history (" + Notifs.count + ")"; onClicked: Notifs.clearAll() }
    }
}
