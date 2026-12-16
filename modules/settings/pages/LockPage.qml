import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Settings → Lock screen: what it shows, and its widgets. Edit layout opens the
// lock screen as a preview where the widgets can be dragged anywhere, resized,
// restyled, added and removed (modules/lock/LockPreview.qml, modules/lock/LockSurface.qml).
Page {
    id: page
    title: "Lock screen"
    sub: "What you see when the screen is locked, and when you log in."

    readonly property var list: Widgets.lockPlace(Config.o.lockWidgets ?? [])

    function openPreview(edit) {
        Ui.settingsOpen = false
        Ui.lockEdit = edit
        Ui.lockPreview = true
    }

    // the big one
    Rectangle {
        width: parent.width
        height: hero.implicitHeight + 36
        radius: Theme.r(28)
        color: Theme.primaryContainer
        Column {
            id: hero
            x: 20; y: 18
            width: parent.width - 40
            spacing: 12
            Row {
                spacing: 14
                MaterialIcon { text: "lock"; fill: 1; size: 34; color: Theme.colOnPrimaryContainer; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "Arrange your lock screen"; font.pixelSize: 17; font.weight: Font.DemiBold; color: Theme.colOnPrimaryContainer }
                    StyledText {
                        text: "Opens it without locking. Drag widgets anywhere, change their size and look, add or remove them."
                        font.pixelSize: 12; color: Theme.colOnPrimaryContainer; opacity: 0.8
                        width: hero.width - 50; wrapMode: Text.Wrap
                    }
                }
            }
            Row {
                spacing: 8
                Chip { filled: true; icon: "edit"; text: "Edit layout"; onClicked: page.openPreview(true) }
                Chip { icon: "visibility"; text: "Preview"; onClicked: page.openPreview(false) }
                Chip { icon: "lock"; text: "Lock now"; onClicked: { Ui.settingsOpen = false; LockState.lock() } }
            }
        }
    }

    // ── the login screen (SDDM), before you're logged in ──
    SettingGroup {
        title: "Login screen"
        visible: LoginScreen.sddm
        SettingRow {
            icon: LoginScreen.installed ? "check_circle" : "login"
            find: "NullRoot login screen | sddm"
            title: LoginScreen.installed ? "NullRoot login screen is on" : "Use the NullRoot login screen"
            sub: LoginScreen.installed
                 ? "It follows your wallpaper, colours, font and clock. Changes below show at the next login."
                 : "Looks like this lock screen. Installing needs your password once (a terminal opens); after that NullRoot keeps it up to date by itself."
            wide: true
            Flow {
                width: parent.width
                spacing: 6
                Chip { icon: "download"; text: "Install"; filled: true; visible: !LoginScreen.installed; onClicked: LoginScreen.install() }
                Chip { icon: "visibility"; text: "Try it"; filled: LoginScreen.installed; onClicked: { Ui.settingsOpen = false; LoginScreen.test() } }
                Chip { icon: "sync"; text: "Update now"; visible: LoginScreen.installed; onClicked: LoginScreen.sync() }
                Chip { icon: "delete"; text: "Back to SDDM's theme"; visible: LoginScreen.installed; onClicked: LoginScreen.remove() }
            }
        }
        SettingRow {
            visible: LoginScreen.msg !== ""
            icon: LoginScreen.msgOk ? "info" : "error"
            title: LoginScreen.msg
        }
        SettingRow {
            icon: "wallpaper"
            title: "Background"
            sub: Config.o.sddmBackground === "wallpaper" ? "Your wallpaper, whichever it is" : Config.o.sddmBackground.replace(Quickshell.env("HOME"), "~")
            Row {
                spacing: 6
                Chip { size: 32; text: "Wallpaper"; selected: Config.o.sddmBackground === "wallpaper"; onClicked: Config.set("sddmBackground", "wallpaper") }
                Chip { size: 32; icon: "image"; text: "This one"; selected: Config.o.sddmBackground !== "wallpaper"
                       onClicked: Config.set("sddmBackground", Wallpapers.still) }
            }
        }
        SliderRow { key: "sddmBlur"; icon: "blur_on"; title: "Blur"; from: 0; to: 1; stepSize: 0.05 }
        SliderRow { key: "sddmDim"; icon: "brightness_6"; title: "Darken"; from: 0; to: 0.8; stepSize: 0.05 }
        ChoiceRow {
            key: "sddmClock"; icon: "schedule"; title: "Clock"
            options: [{ label: "Stacked", value: "stacked" }, { label: "One line", value: "line" }]
        }
        SwitchRow { key: "sddmSeconds"; icon: "timer"; title: "Seconds" }
        SwitchRow { key: "sddmGreeting"; icon: "waving_hand"; title: "Greeting"; sub: "Good evening, and your name" }
        SwitchRow { key: "sddmPower"; icon: "power_settings_new"; title: "Sleep, restart and power off buttons" }
    }

    SettingGroup {
        title: "Shows"
        SwitchRow { key: "lockMedia";   icon: "music_note";    title: "Music controls"; sub: "Play, pause and skip without unlocking" }
        SwitchRow { key: "lockWeather"; icon: "partly_cloudy_day"; title: "Weather";     sub: "Under the clock. Needs a place in Settings → Language & region" }
        SwitchRow { key: "lockNotifs";  icon: "notifications"; title: "Waiting notifications"; sub: "How many, and from which apps. Never what they say." }
        SwitchRow { key: "lockWidgetsOn"; icon: "widgets"; title: "Widgets"; sub: "Only to look at, nothing to press. Notes, photos and to-dos show to anyone at your screen." }
    }

    SettingGroup {
        title: "Widgets on it"
        visible: Config.o.lockWidgetsOn
        Repeater {
            model: page.list
            SettingRow {
                id: lw
                required property var modelData
                readonly property var k: Widgets.kind(modelData.type)
                readonly property real sc: modelData.size ?? 1
                icon: k?.icon ?? "widgets"
                title: k?.name ?? modelData.type
                sub: (modelData.x < 0.34 ? "Left" : modelData.x > 0.66 ? "Right" : "Middle") + ", " + (modelData.y < 0.34 ? "top" : modelData.y > 0.66 ? "bottom" : "centre") + "  ·  " + Math.round(sc * 100) + "%"
                wide: true
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: (lw.k?.styles ?? []).length > 1 ? lw.k.styles : []
                        Chip { required property string modelData; size: 30; text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                               selected: lw.modelData.style === modelData; onClicked: Widgets.lockSet(lw.modelData.type, { style: modelData }) }
                    }
                    Item { width: 8; height: 1 }
                    IconButton { size: 30; icon: "remove"; enabled_: lw.sc > 0.55; onClicked: Widgets.lockSet(lw.modelData.type, { size: Math.round((lw.sc - 0.1) * 10) / 10 }) }
                    IconButton { size: 30; icon: "add"; enabled_: lw.sc < 1.95; onClicked: Widgets.lockSet(lw.modelData.type, { size: Math.round((lw.sc + 0.1) * 10) / 10 }) }
                    Chip { size: 30; icon: "close"; text: "Remove"; onClicked: Widgets.lockRemove(lw.modelData.type) }
                }
            }
        }
        SettingRow {
            visible: page.list.length === 0
            icon: "widgets"
            title: "Nothing yet"
            sub: "Add some below, or with Edit layout"
        }
        SettingRow {
            icon: "add_box"
            title: "Add"
            sub: "Every widget, plugins too. A note, photo, text or sticker shows what you gave it on the desktop. Move them with Edit layout."
            wide: true
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: Widgets.lockKinds.filter(t => !page.list.some(w => w.type === t))
                    Chip { required property string modelData; size: 30; icon: Widgets.kind(modelData)?.icon ?? "widgets"; text: Widgets.kind(modelData)?.name ?? modelData
                           onClicked: Widgets.lockAdd(modelData) }
                }
            }
        }
        SettingRow {
            icon: "restart_alt"
            title: "Start over"
            sub: "Calendar and day progress on the left, weather and sun on the right"
            Chip { icon: "restart_alt"; text: "Reset"; onClicked: Widgets.setLock(Config.defaults.lockWidgets) }
        }
    }
}
