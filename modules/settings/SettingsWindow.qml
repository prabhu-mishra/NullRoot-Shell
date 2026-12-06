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
    minimumSize: Qt.size(720, 460)
    color: Theme.surface

    // closed with the window manager (SUPER + Q, the X…)
    onVisibleChanged: {
        if (!visible) Ui.settingsOpen = false
        else HyprOpts.refresh()
    }

    readonly property var pages: [
        { id: "appearance",    name: "Appearance",     icon: "palette" },
        { id: "wallpaper",     name: "Wallpaper",      icon: "wallpaper" },
        { id: "bar",           name: "Bar",            icon: "toolbar" },
        { id: "controlcenter", name: "Control centre", icon: "tune" },
        { id: "widgets",       name: "Widgets",        icon: "widgets" },
        { id: "notifications", name: "Notifications",  icon: "notifications" },
        { id: "display",       name: "Display",        icon: "monitor" },
        { id: "battery",       name: "Battery",        icon: "battery_full" },
        { id: "lock",          name: "Lock screen",    icon: "lock" },
        { id: "accounts",      name: "Accounts",       icon: "account_circle" },
        { id: "defaultapps",   name: "Default apps",   icon: "apps" },
        { id: "webapps",       name: "Web apps",       icon: "captive_portal" },
        { id: "terminal",      name: "Terminal",       icon: "terminal" },
        { id: "companion",     name: "Companion",      icon: "pets" },
        { id: "plugins",       name: "Plugins",        icon: "extension" },
        { id: "windows",       name: "Windows",        icon: "select_window" },
        { id: "system",        name: "System",         icon: "deployed_code_update" },
        { id: "input",         name: "Keyboard & mouse", icon: "keyboard" },
        { id: "region",        name: "Language & region", icon: "language" },
        { id: "about",         name: "About",          icon: "info" }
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
            width: 240
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            color: Theme.surfaceContainerLow

            Row {
                id: brand
                x: 20; y: 22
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
                        Rectangle {
                            id: item
                            required property var modelData
                            readonly property bool active: win.current === modelData.id
                            width: nav.width
                            height: 48
                            radius: 24
                            color: active ? Theme.secondaryContainer
                                 : ma.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.durShort } }
                            Row {
                                anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                                spacing: 14
                                MaterialIcon {
                                    text: item.modelData.icon
                                    fill: item.active ? 1 : 0
                                    color: item.active ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
                                }
                                StyledText {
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
                    appearance: "AppearancePage", wallpaper: "WallpaperPage", bar: "BarPage",
                    controlcenter: "ControlCenterPage", widgets: "WidgetsPage",
                    notifications: "NotificationsPage", display: "DisplayPage", battery: "BatteryPage", lock: "LockPage", accounts: "AccountsPage", defaultapps: "DefaultAppsPage", webapps: "WebAppsPage", terminal: "TerminalPage", companion: "CompanionPage", plugins: "PluginsPage", windows: "WindowsPage", system: "SystemPage", region: "RegionPage",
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
