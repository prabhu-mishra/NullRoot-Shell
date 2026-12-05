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

    SettingGroup {
        title: "Night light"
        SwitchRow {
            icon: "nightlight"
            title: "Night light"
            sub: NightLight.active ? (Config.o.nightLight ? "On" : "On by schedule") : "Warmer colours, easier on the eyes at night."
            checked: NightLight.active
            onToggled: NightLight.toggle()
        }
        SliderRow {
            key: "nightTemp"
            icon: "thermostat"
            title: "Warmth"
            from: 2500; to: 6000; stepSize: 100
            format: v => Math.round(v) + " K"
        }
        ChoiceRow {
            key: "nightSchedule"
            icon: "schedule"
            title: "Turn on by itself"
            sub: Config.o.nightSchedule === "sun" && !Weather.hasPlace ? "Sunset to sunrise needs your place: set it under Weather below." : ""
            options: [
                { label: "Never", value: "none", icon: "block" },
                { label: "Set times", value: "custom", icon: "schedule" },
                { label: "Sunset to sunrise", value: "sun", icon: "wb_twilight" }
            ]
        }
        SettingRow {
            visible: Config.o.nightSchedule === "custom"
            icon: "more_time"
            title: "From – to"
            Row {
                spacing: 8
                TextBox { width: 90; text: Config.o.nightFrom; inputMask: "99:99"; onEditingFinished: Config.set("nightFrom", text) }
                StyledText { anchors.verticalCenter: parent.verticalCenter; text: "to" }
                TextBox { width: 90; text: Config.o.nightTo; inputMask: "99:99"; onEditingFinished: Config.set("nightTo", text) }
            }
        }
    }

    SettingGroup {
        title: "Weather"
        SettingRow {
            icon: "location_on"
            title: Weather.hasPlace ? Config.o.weatherPlace : "Your place"
            sub: Weather.hasPlace ? (Weather.now ? Math.round(Weather.now.temp) + Weather.unit + " · " + Weather.words(Weather.now.code) : "Loading…")
                                  : "Type a city for the clock's weather and sunset times. Only its location is sent to Open-Meteo (free, no account)."
            wide: true
            Column {
                width: parent.width
                spacing: 6
                Row {
                    width: parent.width
                    spacing: 8
                    TextBox {
                        id: city
                        width: parent.width - (forgetPlace.visible ? forgetPlace.width + 8 : 0)
                        placeholderText: "Search a city…"
                        onTextEdited: searchTimer.restart()
                        Timer { id: searchTimer; interval: 400; onTriggered: Weather.search(city.text) }
                    }
                    Chip { id: forgetPlace; visible: Weather.hasPlace; anchors.verticalCenter: parent.verticalCenter; icon: "close"; text: "Forget"; onClicked: Weather.forget() }
                }
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: Weather.found
                        Chip {
                            required property var modelData
                            icon: "location_on"
                            text: modelData.name + (modelData.admin1 ? ", " + modelData.admin1 : "") + (modelData.country_code ? " · " + modelData.country_code : "")
                            onClicked: { Weather.choose(modelData); city.text = "" }
                        }
                    }
                }
            }
        }
        ChoiceRow {
            key: "weatherUnit"
            icon: "device_thermostat"
            title: "Temperature"
            options: [{ label: "Celsius", value: "c" }, { label: "Fahrenheit", value: "f" }]
        }
    }
}
