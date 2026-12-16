import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Windows"
    sub: "How your windows are arranged and how they look. Changes show right away."

    SettingGroup {
        title: "Layout"
        ChoiceRow {
            icon: "dashboard"
            title: "How windows are arranged"
            sub: current === "master" ? "One big window, the others stacked next to it."
               : current === "scrolling" ? "Windows side by side in a long row; scroll through them."
               : "Every new window splits the space in half."
            current: HyprOpts.value("general:layout", "dwindle")
            changed: HyprOpts.isOverridden("general:layout")
            options: [
                { label: "Split (dwindle)", value: "dwindle" },
                { label: "One big (master)", value: "master" },
                { label: "Scrolling", value: "scrolling" }
            ]
            onChosen: v => HyprOpts.set("general:layout", v)
        }
        HyprSlider { option: "general:gaps_in";  icon: "padding";      title: "Gaps between windows"; unit: "px" }
        HyprSlider { option: "general:gaps_out"; icon: "fit_screen";   title: "Gaps at the screen edge"; unit: "px" }
        HyprSwitch { option: "general:resize_on_border"; icon: "drag_pan"; title: "Resize by dragging borders"; sub: "Grab the edge of a window with the mouse to make it bigger or smaller" }
        SwitchRow {
            key: "floatBar"; icon: "web_asset"
            title: "Titlebar on floating windows"
            sub: "Minimize, maximize, tile and close above the window you're using."
        }
    }

    SettingGroup {
        title: "Picture in picture"
        hint: "The small video window that stays on top"
        advanced: true
        find: "Picture in picture | pip floating video youtube"
        ChoiceRow {
            key: "pipMode"
            icon: "picture_in_picture"
            title: "When you switch workspace"
            sub: Config.o.pipMode === "follow" ? "The video comes with you to every workspace."
                                               : "The video stays on the workspace where you opened it."
            options: [
                { label: "Follow me", value: "follow" },
                { label: "Stay", value: "stay" }
            ]
        }
        ChoiceRow {
            key: "pipSize"
            icon: "aspect_ratio"
            title: "Size"
            options: [
                { label: "Small", value: "small" },
                { label: "Medium", value: "medium" },
                { label: "Large", value: "large" }
            ]
        }
        ChoiceRow {
            key: "pipCorner"
            icon: "picture_in_picture_alt"
            title: "Corner"
            options: [
                { label: "Bottom right", value: "br" },
                { label: "Bottom left", value: "bl" },
                { label: "Top right", value: "tr" },
                { label: "Top left", value: "tl" }
            ]
        }
    }

    SettingGroup {
        title: "Focus border"
        hint: "The coloured line around the window you're using"
        ChoiceRow {
            key: "borderStyle"
            icon: "border_outer"
            title: "Style"
            sub: {
                switch (Config.o.borderStyle) {
                case "flow": return "Your wallpaper colours slowly turn around the focused window."
                case "comet": return "A bright streak travels around the focused window. The easiest to spot."
                case "still": return "A still gradient in your wallpaper colours."
                }
                return "One plain colour."
            }
            options: [
                { label: "Flow", value: "flow", icon: "autorenew" },
                { label: "Comet", value: "comet", icon: "motion_blur" },
                { label: "Still", value: "still", icon: "gradient" },
                { label: "Solid", value: "solid", icon: "square" }
            ]
        }
        SliderRow {
            visible: Config.o.borderStyle === "flow" || Config.o.borderStyle === "comet"
            key: "borderSpeed"
            icon: "speed"
            title: "One turn takes"
            from: 2; to: 20; stepSize: 1
            format: v => Math.round(v) + " s"
        }
        SwitchRow {
            key: "focusGlow"
            icon: "flare"
            title: "Glow around the focused window"
            sub: "A soft shadow in your wallpaper colour; other windows get a plain one."
        }
    }

    SettingGroup {
        title: "Borders, corners and see-through"
        HyprSlider { option: "general:border_size"; icon: "border_style";   title: "Border width"; unit: "px" }
        HyprSlider { option: "decoration:rounding"; icon: "rounded_corner"; title: "Corner rounding"; unit: "px" }
        HyprSlider { option: "decoration:active_opacity";   icon: "opacity"; title: "The window you're using: how solid"; sub: "Lower is more see-through" }
        HyprSlider { option: "decoration:inactive_opacity"; icon: "opacity"; title: "Other windows: how solid"; sub: "Lower is more see-through" }
        HyprSwitch { option: "decoration:dim_inactive"; icon: "brightness_6"; title: "Darken the other windows" }
    }

    SettingGroup {
        title: "Blur and shadows"
        hint: "Looks nice, costs some speed on older computers"
        advanced: true
        HyprSwitch { option: "decoration:blur:enabled"; icon: "blur_on"; title: "Blur behind see-through windows" }
        HyprSlider { option: "decoration:blur:size";    icon: "blur_medium"; title: "Blur strength" }
        HyprSlider { option: "decoration:blur:passes";  icon: "layers";      title: "Blur smoothness"; sub: "Higher is smoother but slower" }
        HyprSwitch { option: "decoration:shadow:enabled"; icon: "shadow"; title: "Window shadows" }
        HyprSlider { option: "decoration:shadow:range";   icon: "blur_linear"; title: "Shadow size"; unit: "px" }
    }

    SettingGroup {
        title: "Animations and logo"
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
