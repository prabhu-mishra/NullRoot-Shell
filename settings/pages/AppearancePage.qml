import QtQuick
import Quickshell
import Quickshell.Io
import "../../config"
import "../../components"
import "../../services"
import "../parts"

Page {
    title: "Appearance"
    sub: "Colours come from your wallpaper. Pick light or dark, a colour style, the font and how round and lively everything is."

    SettingGroup {
        title: "Colours"
        SwitchRow {
            key: "darkMode"
            icon: "dark_mode"
            title: "Dark mode"
            sub: "Also recolours kitty and your window borders"
        }
        ChoiceRow {
            key: "scheme"
            icon: "format_paint"
            title: "Colour style"
            sub: "How colours are picked from the wallpaper"
            options: [
                { label: "Tonal", value: "scheme-tonal-spot" },
                { label: "Vibrant", value: "scheme-vibrant" },
                { label: "Expressive", value: "scheme-expressive" },
                { label: "Fruit salad", value: "scheme-fruit-salad" },
                { label: "Rainbow", value: "scheme-rainbow" },
                { label: "Content", value: "scheme-content" },
                { label: "Fidelity", value: "scheme-fidelity" },
                { label: "Neutral", value: "scheme-neutral" },
                { label: "Mono", value: "scheme-monochrome" }
            ]
        }
        // palette preview
        Item {
            width: parent.width
            height: 64
            Row {
                x: 54
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Repeater {
                    model: [Theme.primary, Theme.primaryContainer, Theme.secondary, Theme.secondaryContainer,
                            Theme.tertiary, Theme.tertiaryContainer, Theme.surfaceContainerHighest, Theme.errorColor]
                    Rectangle {
                        required property color modelData
                        required property int index
                        width: 40; height: 40
                        radius: index % 2 ? Theme.r(12) : 20
                        color: modelData
                        border.width: 1
                        border.color: Theme.withAlpha(Theme.outline, 0.4)
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Text"
        SettingRow {
            id: fontRow
            icon: "font_download"
            title: "Font"
            sub: Config.o.fontFamily
            wide: open
            clickable: true
            changed: Config.o.fontFamily !== Config.defaults.fontFamily
            onReset: Config.reset("fontFamily")
            property bool open: false
            onClicked: open = !open
            MaterialIcon {
                visible: !fontRow.open
                text: "expand_more"
                color: Theme.colOnSurfaceVariant
            }
            Loader {
                active: fontRow.open
                width: parent.width
                sourceComponent: FontPicker { width: parent?.width ?? 400 }
            }
        }
    }

    SettingGroup {
        title: "Shape and motion"
        SliderRow {
            key: "rounding"
            icon: "rounded_corner"
            title: "Corner rounding"
            from: 0; to: 1.5; stepSize: 0.05
        }
        SliderRow {
            key: "panelOpacity"
            icon: "opacity"
            title: "Bar and widget opacity"
            from: 0.5; to: 1; stepSize: 0.01
        }
        ChoiceRow {
            key: "motion"
            icon: "animation"
            title: "Animations"
            sub: "How springy panels and buttons move"
            options: [
                { label: "Off", value: 0 },
                { label: "Fast", value: 0.6 },
                { label: "Normal", value: 1 },
                { label: "Relaxed", value: 1.5 }
            ]
        }
    }
}
