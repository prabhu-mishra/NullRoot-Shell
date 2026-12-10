import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"
import "pages"
import "parts"

// NullRoot Settings: the whole desktop without editing a config file.
// Open it from the control centre's gear, the desktop's right-click menu,
// the launcher, or:  qs -p ~/NullRoot-Shell ipc call settings toggle
FloatingWindow {
    id: win
    title: "NullRoot Settings"
    visible: Ui.settingsOpen
    implicitWidth: 1000
    implicitHeight: 640
    minimumSize: Qt.size(560, 420)
    // narrow window: the rail shrinks to icons (names show on hover)
    readonly property bool compact: width < 940
    color: Theme.surface

    // closed with the window manager (SUPER + Q, the X…)
    onVisibleChanged: {
        if (!visible) Ui.settingsOpen = false
        else { HyprOpts.refresh(); here.restart() }
    }
    // Hyprland may put it on the workspace where the shell was started
    // (initial workspace tracking); it belongs where you are
    Timer { id: here; interval: 150; onTriggered: Ui.bringSettings() }

    // grouped the way people look for things; the rail shows each section's name
    readonly property var pages: [
        { id: "appearance",    name: "Appearance",        icon: "palette",              section: "Look & feel" },
        { id: "wallpaper",     name: "Wallpaper",         icon: "wallpaper",            section: "Look & feel" },
        { id: "looks",         name: "Icons & cursor",    icon: "arrow_selector_tool",  section: "Look & feel" },
        { id: "lock",          name: "Lock screen",       icon: "lock",                 section: "Look & feel" },
        { id: "bar",           name: "Bar",               icon: "toolbar",              section: "Desktop" },
        { id: "controlcenter", name: "Control centre",    icon: "tune",                 section: "Desktop" },
        { id: "widgets",       name: "Widgets",           icon: "widgets",              section: "Desktop" },
        { id: "notifications", name: "Notifications",     icon: "notifications",        section: "Desktop" },
        { id: "windows",       name: "Windows",           icon: "select_window",        section: "Desktop" },
        { id: "companion",     name: "Companion",         icon: "pets",                 section: "Desktop" },
        { id: "display",       name: "Display",           icon: "monitor",              section: "Devices" },
        { id: "input",         name: "Keyboard & mouse",  icon: "keyboard",             section: "Devices" },
        { id: "battery",       name: "Power & battery",   icon: "battery_full",         section: "Devices" },
        { id: "market",        name: "Marketplace",       icon: "storefront",           section: "Apps" },
        { id: "defaultapps",   name: "Default apps",      icon: "apps",                 section: "Apps" },
        { id: "webapps",       name: "Web apps",          icon: "captive_portal",       section: "Apps" },
        { id: "terminal",      name: "Terminal",          icon: "terminal",             section: "Apps" },
        { id: "accounts",      name: "Accounts",          icon: "account_circle",       section: "Apps" },
        { id: "plugins",       name: "Plugins",           icon: "extension",            section: "Apps" },
        { id: "region",        name: "Language & region", icon: "language",             section: "System" },
        { id: "system",        name: "System",            icon: "deployed_code_update", section: "System" },
        { id: "about",         name: "About",             icon: "info",                 section: "System" }
    ]
    readonly property string current: pages.some(p => p.id === Ui.settingsPage) ? Ui.settingsPage : "appearance"

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.settingsOpen = false
        Keys.onPressed: e => {
            if (e.modifiers & Qt.ControlModifier && e.key === Qt.Key_Q) Ui.settingsOpen = false
            const i = win.pages.findIndex(p => p.id === win.current)
            if (e.modifiers & Qt.ControlModifier && e.key === Qt.Key_Tab) Ui.settingsPage = win.pages[(i + 1) % win.pages.length].id
        }

        // ── Navigation rail ──
        Rectangle {
            id: rail
            width: win.compact ? 84 : 240
            Behavior on width { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
            clip: true
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            color: Theme.surfaceContainerLow

            Row {
                id: brand
                x: win.compact ? (rail.width - 44) / 2 : 20; y: 22
                spacing: 12
                NullLogo {
                    id: railLogo
                    size: 44
                    blink: win.visible
                    hovered: railHover.hovered
                    HoverHandler { id: railHover }
                    TapHandler { onTapped: railLogo.play() }
                    Connections { target: win; function onVisibleChanged() { if (win.visible) railLogo.play() } }
                }
                Column {
                    visible: !win.compact
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "NullRoot"; font.pixelSize: 17; font.weight: Font.Bold }
                    StyledText { text: "Settings"; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                }
            }

            Flickable {
                anchors { top: brand.bottom; topMargin: 18; left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 12 }
                contentHeight: nav.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: nav
                    x: 12
                    width: parent.width - 24
                    spacing: 2
                    Repeater {
                        model: win.pages
                        Column {
                            id: entry
                            required property var modelData
                            required property int index
                            width: nav.width
                            // the section's name above its first page
                            // compact: a thin line between sections instead of their names
                            Rectangle {
                                visible: win.compact && entry.index > 0 && win.pages[entry.index - 1].section !== entry.modelData.section
                                x: 18; width: nav.width - 36; height: 1
                                color: Theme.outlineVariant
                            }
                            Item { visible: win.compact && entry.index > 0 && win.pages[entry.index - 1].section !== entry.modelData.section; width: 1; height: 8 }
                            StyledText {
                                visible: !win.compact && (entry.index === 0 || win.pages[entry.index - 1].section !== entry.modelData.section)
                                leftPadding: 16
                                topPadding: entry.index === 0 ? 2 : 14
                                bottomPadding: 6
                                text: entry.modelData.section
                                font.pixelSize: 12; font.weight: Font.DemiBold
                                color: Theme.primary
                            }
                        Rectangle {
                            id: item
                            readonly property var modelData: entry.modelData
                            readonly property bool active: win.current === modelData.id
                            width: nav.width
                            height: 44
                            radius: 24
                            color: active ? Theme.secondaryContainer
                                 : ma.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.durShort } }
                            Row {
                                anchors { left: parent.left; leftMargin: win.compact ? (item.width - 24) / 2 : 16; verticalCenter: parent.verticalCenter }
                                spacing: 14
                                MaterialIcon {
                                    text: item.modelData.icon
                                    fill: item.active ? 1 : 0
                                    color: item.active ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
                                }
                                StyledText {
                                    visible: !win.compact
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: item.modelData.name
                                    font.pixelSize: 14
                                    font.weight: item.active ? Font.DemiBold : Font.Medium
                                    color: item.active ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
                                }
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Ui.settingsPage = item.modelData.id
                            }
                            // compact: the page's name next to the rail while you point at it
                            PopupWindow {
                                visible: win.compact && ma.containsMouse
                                anchor.item: item
                                anchor.rect.x: item.width + 6
                                anchor.rect.y: (item.height - height) / 2
                                implicitWidth: tipText.implicitWidth + 20
                                implicitHeight: 30
                                color: "transparent"
                                Rectangle {
                                    anchors.fill: parent; radius: 15
                                    color: Theme.inverseSurface
                                    StyledText { id: tipText; anchors.centerIn: parent; text: item.modelData.name; font.pixelSize: 12; color: Theme.colInverseOnSurface }
                                }
                            }
                        }
                        }
                    }
                }
            }
        }

        // ── Page ──
        Item {
            id: content
            anchors { left: rail.right; right: parent.right; top: parent.top; bottom: parent.bottom }
            clip: true

            Loader {
                id: loader
                anchors.fill: parent
                asynchronous: false
                source: "pages/" + {
                    appearance: "AppearancePage", wallpaper: "WallpaperPage", looks: "LooksPage", bar: "BarPage",
                    controlcenter: "ControlCenterPage", widgets: "WidgetsPage",
                    notifications: "NotificationsPage", display: "DisplayPage", battery: "BatteryPage", lock: "LockPage", accounts: "AccountsPage", market: "MarketPage", defaultapps: "DefaultAppsPage", webapps: "WebAppsPage", terminal: "TerminalPage", companion: "CompanionPage", plugins: "PluginsPage", windows: "WindowsPage", system: "SystemPage", region: "RegionPage",
                    input: "InputPage", about: "AboutPage"
                }[win.current] + ".qml"
                onLoaded: { item.opacity = 0; item.y = 24; enter.restart() }
            }
            ParallelAnimation {
                id: enter
                NumberAnimation { target: loader.item; property: "opacity"; to: 1; duration: Theme.dur(220) }
                NumberAnimation { target: loader.item; property: "y"; to: 0; duration: Theme.dur(420); easing.type: Easing.OutCubic }
            }
        }
    }
}
