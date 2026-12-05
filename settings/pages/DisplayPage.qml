import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"
import "../parts"

Page {
    title: "Display"
    sub: "Make everything on the screen bigger or smaller: the bar, windows, text and apps."

    SettingGroup {
        title: "Scale and layout"
        ChoiceRow {
            id: scaleRow
            icon: "aspect_ratio"
            title: "Desktop layout size"
            sub: Config.o.displayScale > 0
                 ? "Your desktop is " + (HyprOpts.monitors.length ? HyprOpts.logicalSize(HyprOpts.monitors[0], Config.o.displayScale) : "…")
                 : "Using the size from hyprland.lua (" + (HyprOpts.monitors[0]?.scale ?? 1) + "x)"
            current: Config.o.displayScale
            changed: Config.o.displayScale !== 0
            onReset: HyprOpts.setScale(0)
            options: [
                { label: "1x",    value: 1 },
                { label: "1.20x", value: 1.2 },
                { label: "1.30x", value: 1.3 },
                { label: "1.50x", value: 1.5 }
            ]
            onChosen: v => HyprOpts.setScale(v)
        }
    }

    SettingGroup {
        title: "Screens"
        Repeater {
            model: HyprOpts.monitors
            SettingRow {
                required property var modelData
                icon: "desktop_windows"
                title: modelData.name
                sub: modelData.width + " × " + modelData.height + " at " + Math.round(modelData.refreshRate) + " Hz · scale "
                     + (Math.round(modelData.scale * 100) / 100) + "x · desktop "
                     + Math.round(modelData.width / modelData.scale) + " × " + Math.round(modelData.height / modelData.scale)
            }
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.Wrap
        text: "Hyprland needs a scale that divides your screen into whole pixels, so a size can be rounded a little (1.30x on a 1920 × 1080 screen becomes 1.33x). The ↶ arrow goes back to your hyprland.lua."
        color: Theme.colOnSurfaceVariant
        font.pixelSize: 12
    }
}
