import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Appearance"
    sub: "Pick a theme, or let the colours come from your wallpaper. Pick light or dark, a colour style, the font and how round and lively everything is."

    // ── Theme presets ──
    Column {
        width: parent.width
        spacing: 8
        Component.onCompleted: Themes.ensure()
        StyledText { leftPadding: 8; text: "Themes"; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.primary }
        Flow {
            id: themeFlow
            width: parent.width
            spacing: 10
            readonly property real cardW: (width - 2 * spacing) / 3
            Repeater {
                model: [{ id: "", name: "Your wallpaper", icon: "wallpaper", desc: "Colours from your own wallpaper" }].concat(Themes.list)
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool own: modelData.id === ""
                    readonly property bool current: Config.o.theme === modelData.id
                    width: themeFlow.cardW
                    height: width * 9 / 16 + 58
                    radius: Theme.r(20)
                    color: Theme.surfaceContainerLow
                    border.width: current ? 3 : 1
                    border.color: current ? Theme.primary : Theme.withAlpha(Theme.outlineVariant, 0.6)
                    scale: cardMouse.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutBack } }
                    ClippingRectangle {
                        x: 6; y: 6
                        width: parent.width - 12; height: width * 9 / 16
                        radius: Theme.r(15)
                        color: card.own ? Theme.surfaceContainerHigh : (card.modelData.seed ?? Theme.primary)
                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 480
                            source: card.own ? "file://" + Wallpapers.stillOf(Config.o.themeBackup?.wallpaper ?? Wallpapers.current)
                                  : (Themes.ready || card.modelData.user) ? "file://" + Themes.wall(card.modelData.id) : ""
                        }
                        Rectangle {
                            visible: card.current
                            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 8
                            width: 28; height: 28; radius: 14
                            color: Theme.primary
                            MaterialIcon { anchors.centerIn: parent; text: "check"; size: 18; color: Theme.colOnPrimary }
                        }
                    }
                    Row {
                        x: 12
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                        spacing: 10
                        Rectangle {
                            width: 30; height: 30; radius: 15
                            anchors.verticalCenter: parent.verticalCenter
                            color: card.own ? Theme.secondaryContainer : card.modelData.seed
                            MaterialIcon { anchors.centerIn: parent; text: card.modelData.icon; size: 18; color: card.own ? Theme.colOnSecondaryContainer : "#1b1b1b" }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            StyledText { text: card.modelData.name; font.pixelSize: 14; font.weight: Font.DemiBold }
                            StyledText { text: card.modelData.desc; font.pixelSize: 11; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant; width: card.width - 64; elide: Text.ElideRight }
                        }
                    }
                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.own ? Themes.reset() : Themes.apply(card.modelData.id)
                    }
                    IconButton {
                        visible: !!card.modelData.user
                        anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                        size: 32; icon: "delete"
                        onClicked: Themes.removeUser(card.modelData.id)
                    }
                }
            }
        }
        StyledText {
            leftPadding: 8
            width: parent.width
            wrapMode: Text.Wrap
            text: Themes.pending ? "Drawing the theme wallpapers…"
                : "A theme sets the wallpaper, colours, font, corners and focus border. Change anything afterwards as you like; “Your wallpaper” puts your own look back."
            font.pixelSize: 12; color: Theme.colOnSurfaceVariant
        }
        // add a theme from a git URL (or a folder)
        Row {
            width: parent.width
            spacing: 10
            TextBox {
                id: themeUrl
                width: parent.width - addTheme.width - 10
                placeholderText: "Add a theme: paste its git URL (NullRoot or other Hyprland themes)"
                onAccepted: Themes.install(text)
            }
            Chip { id: addTheme; anchors.verticalCenter: parent.verticalCenter; icon: "add"; text: "Add"; filled: true; onClicked: Themes.install(themeUrl.text) }
        }
        StyledText {
            visible: Themes.installMsg !== ""
            leftPadding: 8
            text: Themes.installMsg
            font.pixelSize: 12; color: Themes.installMsg.startsWith("Added") || Themes.installMsg.startsWith("Down") ? Theme.primary : Theme.errorColor
        }
        SwitchRow {
            key: "themeIntro"; icon: "animation"
            title: "Theme intro"
            sub: "A short reveal of the new wallpaper when you pick a theme. Videos in your wallpaper folder play as live wallpapers."
        }
    }

    SettingGroup {
        title: "Colours"
        SwitchRow {
            key: "darkMode"
            icon: "dark_mode"
            title: "Dark mode"
            sub: "Also recolours kitty and your window borders"
        }
        // where the colours come from: your wallpaper, or a ready-made theme
        SettingRow {
            icon: "palette"
            title: "Colours from"
            sub: Palettes.fromWallpaper ? "Your wallpaper. Or pick a ready-made theme; the wallpaper stays, the whole desktop and your apps take its colours."
               : Palettes.current ? Palettes.current.name + (!Config.o.darkMode && !Palettes.current.hasLight ? " (dark only, so it stays dark)" : "")
                                    + ". Wallpaper and terminal, apps and borders follow it." : ""
            wide: true
            Flow {
                width: parent.width
                spacing: 10
                // the wallpaper
                Column {
                    spacing: 5
                    readonly property bool cur: Palettes.fromWallpaper
                    Rectangle {
                        width: 128; height: 80; radius: Theme.r(16)
                        color: Theme.surfaceContainerHighest
                        border.width: parent.cur ? 3 : 1
                        border.color: parent.cur ? Theme.primary : Theme.outlineVariant
                        ClippingRectangle {
                            anchors.fill: parent; anchors.margins: parent.border.width
                            radius: parent.radius - parent.border.width
                            color: "transparent"
                            Image { anchors.fill: parent; source: Wallpapers.still ? "file://" + Wallpapers.still : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(256, 160) }
                            Row {
                                anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                                spacing: 4
                                Repeater { model: 3; Rectangle { required property int index; width: 14; height: 14; radius: 7; border.width: 1; border.color: "#40000000"
                                    color: Palettes.fromWallpaper ? [Theme.primary, Theme.secondary, Theme.tertiary][index] : "#cccccc" } }
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Palettes.use("wallpaper") }
                    }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "Wallpaper"; font.pixelSize: 12; font.weight: parent.cur ? Font.Bold : Font.Normal }
                }
                // the themes
                Repeater {
                    model: Palettes.list
                    Column {
                        id: pc
                        required property var modelData
                        readonly property bool cur: Config.o.palette === modelData.id
                        readonly property var v: Config.o.darkMode || !modelData.hasLight ? modelData.dark : modelData.light
                        spacing: 5
                        Rectangle {
                            width: 128; height: 80; radius: Theme.r(16)
                            color: pc.v.bg
                            border.width: pc.cur ? 3 : 1
                            border.color: pc.cur ? Theme.primary : Theme.outlineVariant
                            // a little window in the theme's colours
                            Rectangle {
                                x: 10; y: 10; width: parent.width - 20; height: 34; radius: 8
                                color: pc.v.card
                                Rectangle { x: 8; y: 9; width: 46; height: 5; radius: 3; color: pc.v.fg }
                                Rectangle { x: 8; y: 20; width: 70; height: 4; radius: 2; color: pc.v.fg; opacity: 0.45 }
                                Rectangle { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                    width: 20; height: 12; radius: 6; color: pc.v.swatch[0] }
                            }
                            Row {
                                anchors { left: parent.left; bottom: parent.bottom; leftMargin: 10; bottomMargin: 9 }
                                spacing: 4
                                Repeater { model: pc.v.swatch; Rectangle { required property color modelData; width: 14; height: 14; radius: 7; color: modelData } }
                            }
                            MaterialIcon {
                                visible: !pc.modelData.hasLight
                                anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                                text: "dark_mode"; size: 14; color: pc.v.fg; opacity: 0.6
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Palettes.use(pc.modelData.id) }
                        }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: pc.modelData.name; font.pixelSize: 12; font.weight: pc.cur ? Font.Bold : Font.Normal }
                    }
                }
            }
        }
        // the theme's own colours to lead with
        SettingRow {
            visible: Palettes.shown !== null
            icon: "colorize"
            title: "Main colour"
            sub: Palettes.current ? "From " + Palettes.current.name + "'s own palette" : ""
            wide: true
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: Palettes.shown ? Object.keys(Palettes.shown.accents) : []
                    Column {
                        id: ac
                        required property string modelData
                        readonly property bool cur: (Config.o.paletteAccent || Palettes.shown.primary) === modelData
                        spacing: 3
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 34; height: 34; radius: 17
                            color: Palettes.shown.accents[ac.modelData]
                            border.width: ac.cur ? 3 : 0
                            border.color: Theme.colOnSurface
                            MaterialIcon { anchors.centerIn: parent; visible: ac.cur; text: "check"; size: 18; color: Theme.surface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Palettes.accent(ac.modelData) }
                        }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: ac.modelData; font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                    }
                }
            }
        }
        ChoiceRow {
            visible: Palettes.fromWallpaper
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
        title: "App colours"
        SettingRow {
            icon: "info"
            title: "Your other apps in the same colours"
            sub: "They follow every wallpaper and theme change. Switch one off and that app goes back to its own look. Most apps need a restart to pick it up."
        }
        SwitchRow {
            key: "appGtk"; icon: "web_asset"; title: "GTK apps"
            sub: "GNOME and GTK apps, light/dark. Firefox on its System theme follows too." + (gtkHint ? " For full GTK 3 colours: sudo pacman -S adw-gtk-theme" : "")
            onToggled: on => ColorGen.setApps("gtk", on)
        }
        SwitchRow {
            key: "appQt"; icon: "folder_open"; title: "Qt and KDE apps"
            sub: "Dolphin, KDE Connect… (KDE colour scheme + qt6ct)." + (qtHint ? " Needs: sudo pacman -S qt6ct, then log in again." : "")
            onToggled: on => ColorGen.setApps("qt", on)
        }
        SwitchRow {
            key: "appFirefox"; icon: "public"; title: "Firefox look"
            sub: "Rounded Material tabs and toolbar in your colours. Restart Firefox once after switching."
            onToggled: on => ColorGen.setApps("firefox", on)
        }
        SwitchRow {
            key: "appBrowser"; icon: "travel_explore"; title: "Brave and Chromium browsers"
            sub: "Brave, Chromium, Chrome, Vivaldi, Edge: toolbar colour and light/dark, right away and on every start."
            onToggled: on => ColorGen.setApps("browser", on)
        }
        SwitchRow {
            key: "appExtra"; icon: "extension"; title: "Discord, VS Code, Spotify, btop, Neovim"
            sub: "Vesktop/Vencord: pick the NullRoot theme. VS Code: the NullRoot colour theme. Spotify: spicetify config current_theme NullRoot. btop picks it by itself. Neovim: :colorscheme nullroot"
            onToggled: on => ColorGen.setApps("extra", on)
        }
    }
    // install hints, only when something is missing
    property bool gtkHint: false
    property bool qtHint: false
    Process {
        running: true
        command: ["sh", "-c", "[ -d /usr/share/themes/adw-gtk3 ] || echo gtk; command -v qt6ct >/dev/null || echo qt"]
        stdout: StdioCollector { onStreamFinished: { gtkHint = text.includes("gtk"); qtHint = text.includes("qt") } }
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
