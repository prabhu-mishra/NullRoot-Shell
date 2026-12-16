import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// The first page: the mode, the switches you flip every day, and shortcuts
// to what people change most. Each one opens Settings right at that row.
Page {
    id: page
    title: "Home"
    sub: "The things you change most. For anything else, just start typing."

    readonly property int cols: width < 620 ? 2 : 3

    component Tile: Rectangle {
        id: tile
        property string icon
        property string name
        property string state_
        property bool on: false
        signal clicked()
        width: (parent.width - (page.cols - 1) * 10) / page.cols
        height: 68
        radius: Theme.r(22)
        color: on ? Theme.secondaryContainer : Theme.surfaceContainerLow
        Behavior on color { ColorAnimation { duration: Theme.durShort } }
        readonly property color fg: on ? Theme.colOnSecondaryContainer : Theme.colOnSurface
        Rectangle { anchors.fill: parent; radius: parent.radius; color: tile.fg; opacity: tileMouse.pressed ? Theme.pressOpacity : tileMouse.containsMouse ? Theme.hoverOpacity : 0 }
        MaterialIcon { id: tileIcon; x: 18; anchors.verticalCenter: parent.verticalCenter; text: tile.icon; fill: tile.on ? 1 : 0; color: tile.fg }
        Column {
            anchors { left: tileIcon.right; leftMargin: 14; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            StyledText { width: parent.width; elide: Text.ElideRight; text: tile.name; font.pixelSize: 14; font.weight: Font.DemiBold; color: tile.fg }
            StyledText { width: parent.width; elide: Text.ElideRight; text: tile.state_; font.pixelSize: 12; font.weight: Font.Normal; color: tile.on ? tile.fg : Theme.colOnSurfaceVariant }
        }
        MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.clicked() }
    }
    component Heading: StyledText { leftPadding: 8; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.primary }

    Column {
        width: parent.width; spacing: 8
        Heading { text: "Mode" }
        Flow {
            width: parent.width; spacing: 10
            Tile { icon: "auto_awesome"; name: "Normal"; state_: "Everything on"; on: Config.o.mode === "normal"; onClicked: Modes.set("normal") }
            Tile { icon: "code"; name: "Developer"; state_: "Cooler, for heavy work"; on: Config.o.mode === "developer"; onClicked: Modes.set("developer") }
            Tile { icon: "speed"; name: "Lite"; state_: "Fast on old laptops"; on: Config.o.mode === "lite"; onClicked: Modes.set("lite") }
        }
    }
    Column {
        width: parent.width; spacing: 8
        Heading { text: "Quick switches" }
        Flow {
            width: parent.width; spacing: 10
            Tile { icon: "dark_mode"; name: "Dark mode"; on: Config.o.darkMode; state_: on ? "On" : "Off"; onClicked: Config.set("darkMode", !on) }
            Tile { icon: "nightlight"; name: "Night light"; on: NightLight.active; state_: on ? "On, warmer screen" : "Off"; onClicked: NightLight.toggle() }
            Tile { icon: "do_not_disturb_on"; name: "Silent mode"; on: Notifs.dnd; state_: on ? "On, no pop-ups" : "Off"; onClicked: Notifs.setDnd(!on) }
            Tile { icon: "coffee"; name: "Stay awake"; on: Idle.caffeine; state_: on ? "On, won't sleep" : "Off"; onClicked: Idle.toggleCaffeine() }
            Tile { icon: "widgets"; name: "Desktop widgets"; on: Config.o.widgetsEnabled; state_: on ? "Shown" : "Hidden"; onClicked: Config.set("widgetsEnabled", !on) }
            Tile { icon: "pets"; name: "Momo"; on: Config.o.momoEnabled; state_: on ? "Around" : "Hidden"; onClicked: Config.set("momoEnabled", !on) }
        }
    }
    SettingGroup {
        title: "Changed most often"
        Repeater {
            model: [
                { icon: "palette",       t: "Theme",                   s: Config.o.theme ? "Now: " + (Themes.list.find(x => x.id === Config.o.theme)?.name ?? Config.o.theme) : "Colours from your wallpaper", p: "appearance", at: "" },
                { icon: "wallpaper",     t: "Wallpaper",               s: "Pick the picture behind everything", p: "wallpaper", at: "" },
                { icon: "zoom_in",       t: "Make everything bigger or smaller", s: "The whole screen, only NullRoot, or only text", p: "display", at: "Size" },
                { icon: "toolbar",       t: "Bar, notch or island",    s: "Now: " + Config.o.barStyle, p: "bar", at: "Style" },
                { icon: "battery_charging_full", t: "Stop charging at", s: Config.o.chargeLimit > 0 && Config.o.chargeLimit < 100 ? "Now: " + Config.o.chargeLimit + "%" : "Makes the battery last more years", p: "battery", at: "Stop charging at", hide: !Battery.present },
                { icon: "bedtime",       t: "When the screen locks and sleeps", s: "Screensaver, lock, screen off, sleep", p: "battery", at: "When you're away" },
                { icon: "open_in_browser", t: "Default browser and apps", s: "What opens links, files and videos", p: "defaultapps", at: "" },
                { icon: "storefront",    t: "Get themes, widgets and plugins", s: "The marketplace", p: "market", at: "" }
            ].filter(m => !m.hide)
            SettingRow {
                required property var modelData
                icon: modelData.icon; title: modelData.t; sub: modelData.s
                clickable: true
                onClicked: SettingsIndex.go(modelData.p, modelData.at)
                MaterialIcon { text: "chevron_right"; color: Theme.colOnSurfaceVariant }
            }
        }
    }
}
