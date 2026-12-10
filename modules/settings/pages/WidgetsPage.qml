import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Widgets"
    sub: "Widgets sit on your wallpaper, under your windows. Add them here, then drag them where you want in edit mode."

    SettingGroup {
        SwitchRow { key: "widgetsEnabled"; icon: "widgets"; title: "Show desktop widgets" }
        ChoiceRow {
            key: "modeWidgets"
            icon: "speed"
            title: "In Developer and Lite mode"
            sub: Config.o.modeWidgets === "none" ? "Every widget is hidden while Developer or Lite mode is on."
               : Config.o.modeWidgets === "all" ? "Every widget stays, even the busy ones."
               : "Light widgets stay (clock, calendar, to-do, notes, plugin widgets like Screen time); busy ones hide (visualiser, lyrics, graphs, pictures)."
            options: [{ label: "Keep light ones", value: "light" }, { label: "Hide all", value: "none" }, { label: "Keep all", value: "all" }]
            onChosen: v => Config.set("modeWidgets", v)
        }
        SettingRow {
            icon: "add_box"
            title: "Add widgets"
            sub: "Browse every widget and look by category; click one, or drag it onto the desktop."
            clickable: true
            onClicked: { Config.set("widgetsEnabled", true); Ui.settingsOpen = false; Ui.widgetGallery = true }
            Chip { text: "Open gallery"; icon: "add"; filled: true; onClicked: parent.parent.clicked() }
        }
        SettingRow {
            icon: "edit"
            title: "Arrange widgets"
            sub: "Drag to move, −/+ resize, ⚙ options, the palette changes the look, × removes. Or right-click the desktop."
            clickable: true
            onClicked: { Config.set("widgetsEnabled", true); Ui.settingsOpen = false; Ui.widgetEdit = true }
            Chip { text: "Edit layout"; icon: "open_with"; filled: true; onClicked: parent.parent.clicked() }
        }
    }


    SettingGroup {
        title: "On your desktop"
        Repeater {
            model: Widgets.items
            SettingRow {
                id: wr
                required property var modelData
                required property int index
                readonly property var kind: Widgets.kind(modelData.type)
                icon: kind?.icon ?? "widgets"
                title: kind?.name ?? modelData.type
                sub: (kind?.styles.length ?? 0) > 1 ? "Look: " + modelData.style : ""
                Row {
                    spacing: 4
                    Repeater {
                        model: (wr.kind?.styles.length ?? 0) > 1 ? wr.kind.styles : []
                        Chip {
                            required property string modelData
                            size: 32
                            text: modelData
                            selected: wr.modelData.style === modelData
                            onClicked: Widgets.update(wr.modelData.id, { style: modelData })
                        }
                    }
                    IconButton { icon: "delete"; onClicked: Widgets.remove(wr.modelData.id) }
                }
            }
        }
        SettingRow {
            visible: Widgets.items.length === 0
            icon: "info"
            title: "No widgets yet"
            sub: "Add one above."
        }
    }

    Row {
        spacing: 8
        Chip { icon: "restart_alt"; text: "Reset to the default layout"; onClicked: Widgets.resetLayout() }
    }
}
