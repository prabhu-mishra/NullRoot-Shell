import QtQuick
import Quickshell
import Quickshell.Io
import "../../config"
import "../../components"
import "../../services"
import "../parts"

Page {
    title: "Bar"
    sub: "Where the bar sits, how it looks and what it shows."

    SettingGroup {
        title: "Position"
        ChoiceRow {
            key: "barPosition"
            icon: "dock_to_bottom"
            title: "Screen edge"
            sub: Theme.barVertical ? "On the side, the bar becomes a column: the clock stacks, the song title and window title hide." : "Windows make room for it automatically."
            options: [
                { label: "Top", value: "top", icon: "vertical_align_top" },
                { label: "Bottom", value: "bottom", icon: "vertical_align_bottom" },
                { label: "Left", value: "left", icon: "align_horizontal_left" },
                { label: "Right", value: "right", icon: "align_horizontal_right" }
            ]
        }
        SliderRow {
            id: roundRow
            key: "barRadius"
            icon: "rounded_corner"
            title: "Corner rounding"
            from: 0; to: 16; stepSize: 1
            format: v => v >= 16 ? "Pill" : v <= 0 ? "Square" : Math.round(v) + " px"
        }
        Flow {
            width: parent.width
            leftPadding: 56
            spacing: 6
            Chip { size: 32; text: "Square"; selected: Config.o.barRadius === 0; onClicked: Config.set("barRadius", 0) }
            Chip { size: 32; text: "Soft"; selected: Config.o.barRadius === 8; onClicked: Config.set("barRadius", 8) }
            Chip { size: 32; text: "Pill"; selected: Config.o.barRadius === 16; onClicked: Config.set("barRadius", 16) }
            Chip {
                size: 32
                icon: "select_window"
                text: "Match windows (" + Math.round(HyprOpts.values["decoration:rounding"] ?? 0) + " px)"
                onClicked: Config.set("barRadius", Math.min(16, Math.round(HyprOpts.values["decoration:rounding"] ?? 0)))
            }
        }
        SwitchRow { key: "dynIsland"; icon: "pill"; title: "Dynamic island"; sub: "The clock grows to show volume, brightness, new songs, charging and toggles" }
        SwitchRow {
            key: "barBorder"
            icon: "border_outer"
            title: "Animated border"
            sub: "Same style and speed as your focused window's border (Settings → Windows → Focus border)."
        }
    }

    SettingGroup {
        title: "Style"
        Item {
            width: parent.width
            height: 150
            Row {
                anchors.centerIn: parent
                spacing: 16
                Repeater {
                    model: [{ v: "islands", name: "Islands" }, { v: "strip", name: "Strip" }]
                    Column {
                        id: opt
                        required property var modelData
                        readonly property bool cur: Config.o.barStyle === modelData.v
                        spacing: 8
                        Rectangle {
                            width: 250; height: 104
                            radius: Theme.r(20)
                            color: Theme.surfaceContainerHighest
                            border.width: opt.cur ? 3 : 1
                            border.color: opt.cur ? Theme.primary : Theme.outlineVariant
                            // mini bar
                            Item {
                                x: 12; y: 12; width: parent.width - 24; height: 18
                                Rectangle { visible: opt.modelData.v === "strip"; anchors.fill: parent; radius: 4; color: Theme.surfaceContainer }
                                Repeater {
                                    // [x from left (negative = from right, 0.5 = centred), width]
                                    model: [[4, 14], [22, 40], [66, 28], [0.5, 44], [-48, 32], [-16, 12]]
                                    Rectangle {
                                        required property var modelData
                                        readonly property real px: modelData[0]
                                        x: px === 0.5 ? (parent.width - width) / 2 : px < 0 ? parent.width + px : px
                                        width: modelData[1]; height: 12; radius: 6
                                        y: 3
                                        color: opt.modelData.v === "islands" ? Theme.surfaceContainer : Theme.withAlpha(Theme.primary, 0.35)
                                        border.width: opt.modelData.v === "islands" ? 1 : 0
                                        border.color: Theme.outlineVariant
                                    }
                                }
                            }
                            Rectangle { x: 12; y: 40; width: parent.width - 24; height: parent.height - 52; radius: 8; color: Theme.withAlpha(Theme.colOnSurface, 0.05) }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.set("barStyle", opt.modelData.v) }
                        }
                        Chip {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: opt.modelData.name
                            selected: opt.cur
                            onClicked: Config.set("barStyle", opt.modelData.v)
                        }
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Modules"
        SwitchRow { key: "barStart";        icon: "apps";             title: "Start button";       sub: "Opens the launcher" }
        SwitchRow { key: "barMedia";        icon: "music_note";       title: "Now playing" }
        SwitchRow { key: "barActiveWindow"; icon: "web_asset";        title: "Window title";       sub: "Shown when nothing is playing" }
        SwitchRow { key: "barTray";         icon: "more_horiz";       title: "Tray icons" }
        SwitchRow { key: "barNotifs";       icon: "notifications";    title: "Notification bell" }
        SwitchRow { key: "updatesCheck";    icon: "system_update_alt"; title: "Updates";          sub: "Shows when Arch or AUR updates are waiting (checked every 2 hours, no password)" }
        SwitchRow { key: "barPhone";        icon: "smartphone";       title: "Phone battery"; sub: "When a phone or tablet is connected through KDE Connect." }
        SwitchRow { key: "barPower";        icon: "power_settings_new"; title: "Power button" }
    }

    SettingGroup {
        title: "Workspaces"
        SliderRow {
            key: "workspaceCount"
            icon: "grid_view"
            title: "Workspaces always shown"
            from: 1; to: 10; stepSize: 1
            format: v => Math.round(v)
        }
        SwitchRow {
            key: "wsPerMonitor"; icon: "screenshot_monitor"
            title: "Each screen shows its own workspaces"
            sub: "With more than one screen. Super + Ctrl + , / . moves focus between screens; add Shift to take the window along."
        }
    }

    SettingGroup {
        title: "Clock"
        SwitchRow { key: "clock24h";     icon: "schedule";       title: "24-hour time" }
        SwitchRow { key: "clockSeconds"; icon: "timer";          title: "Show seconds" }
        SwitchRow { key: "clockDate";    icon: "calendar_today"; title: "Show the date" }
    }
}
