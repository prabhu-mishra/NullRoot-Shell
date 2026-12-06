import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Settings → Icons & cursor (services/Looks.qml, scripts/looks.py)
Page {
    id: page
    title: "Icons & cursor"
    sub: "Pick how app icons and the mouse pointer look, everywhere: GTK and Qt apps, Dolphin, and Hyprland. Themes you install show up here by themselves."

    Component.onCompleted: Looks.scan()
    property bool iconsChanged: false           // picked a new icon theme while this page is open

    // a card to pick: pictures, name, a tick when it's the one in use
    component ThemeCard: Rectangle {
        id: card
        property string name: ""
        property var samples: []
        property bool cur: false
        property int pic: 28
        signal picked()
        width: grid.cellW
        height: 96
        radius: Theme.r(20)
        color: cur ? Theme.primaryContainer : hov.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
        border.width: cur ? 2 : 0
        border.color: Theme.primary
        Behavior on color { ColorAnimation { duration: Theme.dur(160) } }
        Row {
            x: 14; y: 16
            spacing: 8
            Repeater {
                model: card.samples
                Image {
                    required property string modelData
                    width: card.pic; height: card.pic
                    sourceSize: Qt.size(card.pic * 2, card.pic * 2)
                    source: "file://" + modelData
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true
                }
            }
        }
        StyledText {
            x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            width: parent.width - 52; elide: Text.ElideRight
            text: card.name
            font.pixelSize: 13; font.weight: Font.DemiBold
            color: card.cur ? Theme.colOnPrimaryContainer : Theme.colOnSurface
        }
        Rectangle {
            visible: card.cur
            anchors { right: parent.right; bottom: parent.bottom; margins: 10 }
            width: 24; height: 24; radius: 12
            color: Theme.primary
            MaterialIcon { anchors.centerIn: parent; text: "check"; size: 16; fill: 1; color: Theme.colOnPrimary }
        }
        MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.picked() }
    }

    Item {
        width: parent.width; height: 40
        visible: !Looks.loaded
        LoadingIndicator { width: 36; height: 36 }
    }

    // ── icons ──
    SettingGroup {
        title: "App icons"
        visible: Looks.loaded
        Grid {
            id: grid
            x: 8; width: parent.width - 16
            topPadding: 8; bottomPadding: 8
            columns: Math.max(1, Math.floor((width + 10) / 250))
            spacing: 10
            readonly property real cellW: (width - (columns - 1) * spacing) / columns
            Repeater {
                model: Looks.icons
                ThemeCard {
                    required property var modelData
                    name: modelData.name
                    samples: modelData.samples
                    cur: modelData.id === Looks.currentIcons
                    onPicked: { if (modelData.id !== Looks.currentIcons) page.iconsChanged = true; Looks.setIcons(modelData.id) }
                }
            }
        }
        SettingRow {
            icon: "restart_alt"
            title: page.iconsChanged ? "Restart NullRoot to see them in the shell" : "Apps that are open"
            sub: page.iconsChanged
                 ? "The launcher, notifications and tray read icons when NullRoot starts. Apps you open now already use the new ones; open ones change when you open them again."
                 : "They pick up new icons when you open them again. NullRoot's own icons change after a restart."
            Chip {
                icon: "restart_alt"; text: "Restart NullRoot"; filled: page.iconsChanged
                onClicked: Quickshell.execDetached(["setsid", "sh", Quickshell.shellDir + "/scripts/selfupdate.sh", "restart"])
            }
        }
    }

    // ── cursor ──
    SettingGroup {
        title: "Mouse pointer"
        visible: Looks.loaded
        Grid {
            id: cgrid
            x: 8; width: parent.width - 16
            topPadding: 8; bottomPadding: 8
            columns: grid.columns
            spacing: 10
            Repeater {
                model: Looks.cursors
                ThemeCard {
                    required property var modelData
                    width: grid.cellW
                    name: modelData.name
                    samples: modelData.samples
                    pic: 32
                    cur: modelData.id === Looks.currentCursor
                    onPicked: Looks.setCursor(modelData.id, Looks.currentSize)
                }
            }
        }
        SettingRow {
            icon: "format_size"
            title: "Pointer size"
            sub: "Changes right away."
            Row {
                spacing: 6
                Repeater {
                    model: [24, 32, 40, 48]
                    Chip {
                        required property int modelData
                        text: String(modelData)
                        filled: Looks.currentSize === modelData
                        onClicked: Looks.setCursor(Looks.currentCursor || "Adwaita", modelData)
                    }
                }
            }
        }
    }

    // ── more to install ──
    SettingGroup {
        title: "Get more themes"
        visible: Looks.loaded
        Repeater {
            model: Looks.catalogue
            SettingRow {
                required property var modelData
                icon: modelData.kind === "icons" ? "apps" : "arrow_selector_tool"
                title: modelData.name + (modelData.kind === "icons" ? "  ·  icons" : "  ·  cursor") + (modelData.aur ? "  ·  AUR" : "")
                sub: modelData.about + (modelData.aur && !Looks.helper ? ". Needs an AUR helper (Settings → System)." : "")
                Chip {
                    visible: !modelData.installed
                    icon: "download"; text: "Install"
                    enabled: !modelData.aur || Looks.helper
                    onClicked: Looks.install(modelData)
                }
                StyledText {
                    visible: modelData.installed
                    text: "Installed"; color: Theme.primary
                    font.pixelSize: 13; font.weight: Font.DemiBold
                }
            }
        }
        SettingRow {
            icon: "info"
            title: "Install runs in a terminal"
            sub: "So you can see what it does and type your password. Once it's done, the theme shows up above by itself."
        }
    }
}
