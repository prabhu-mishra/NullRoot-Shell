import QtQuick
import Quickshell
import Quickshell.Io
import "../../config"
import "../../components"
import "../../services"
import "../parts"

Page {
    title: "Windows"
    sub: "Gaps, borders, corners, blur and animations, applied live to Hyprland. Your hyprland.lua stays untouched: NullRoot re-applies what you change here each time it starts."

    SettingGroup {
        title: "Layout"
        ChoiceRow {
            icon: "dashboard"
            title: "Tiling layout"
            current: HyprOpts.value("general:layout", "dwindle")
            changed: HyprOpts.isOverridden("general:layout")
            options: [
                { label: "Dwindle", value: "dwindle" },
                { label: "Master", value: "master" },
                { label: "Scrolling", value: "scrolling" }
            ]
            onChosen: v => HyprOpts.set("general:layout", v)
        }
        HyprSlider { option: "general:gaps_in";  icon: "padding";      title: "Gaps between windows"; unit: "px" }
        HyprSlider { option: "general:gaps_out"; icon: "fit_screen";   title: "Gaps at the screen edge"; unit: "px" }
        HyprSwitch { option: "general:resize_on_border"; icon: "drag_pan"; title: "Resize by dragging borders" }
    }

    SettingGroup {
        title: "Look"
        HyprSlider { option: "general:border_size"; icon: "border_style";   title: "Border width"; unit: "px" }
        HyprSlider { option: "decoration:rounding"; icon: "rounded_corner"; title: "Corner rounding"; unit: "px" }
        HyprSlider { option: "decoration:active_opacity";   icon: "opacity"; title: "Focused window opacity" }
        HyprSlider { option: "decoration:inactive_opacity"; icon: "opacity"; title: "Other windows opacity" }
        HyprSwitch { option: "decoration:dim_inactive"; icon: "brightness_6"; title: "Dim unfocused windows" }
    }

    SettingGroup {
        title: "Blur and shadows"
        HyprSwitch { option: "decoration:blur:enabled"; icon: "blur_on"; title: "Blur behind see-through windows" }
        HyprSlider { option: "decoration:blur:size";    icon: "blur_medium"; title: "Blur size" }
        HyprSlider { option: "decoration:blur:passes";  icon: "layers";      title: "Blur passes"; sub: "More is smoother but costs GPU" }
        HyprSwitch { option: "decoration:shadow:enabled"; icon: "shadow"; title: "Window shadows" }
        HyprSlider { option: "decoration:shadow:range";   icon: "blur_linear"; title: "Shadow size"; unit: "px" }
    }

    SettingGroup {
        title: "Motion"
        HyprSwitch { option: "animations:enabled"; icon: "animation"; title: "Window animations" }
        HyprSwitch { option: "misc:disable_hyprland_logo"; icon: "hide_image"; title: "Hide the Hyprland logo" }
    }

    Row {
        spacing: 8
        Chip {
            icon: "restart_alt"
            text: "Forget changes (back to hyprland.lua)"
            onClicked: HyprOpts.resetAll()
        }
    }
}
