import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Agents (Super+Ctrl+X): your coding agents in one list. Star the default
// (Super+G and the drop-down console use it), open one in a terminal, or find
// one to install.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-agents"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    Springy { id: spring; open: Ui.panel === "agents"; onOpenChanged: if (open) { Agents.refresh(); card.forceActiveFocus() } }
    readonly property var installed: Agents.list.filter(a => a.installed)
    readonly property var others: Agents.list.filter(a => !a.installed)

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.35 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: 440
        height: Math.min(parent.height - 120, col.implicitHeight + 32)
        anchors { right: parent.right; rightMargin: 16 }
        y: Theme.barPosition === "top" ? Theme.barHeight + 8 : 16
        opacity: Math.min(1, spring.value)
        transform: Translate { x: (1 - spring.value) * 40 }
        radius: Theme.r(28)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true
        Keys.onEscapePressed: Ui.close()
        MouseArea { anchors.fill: parent }

        Flickable {
            anchors { fill: parent; margins: 16 }
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: col
                width: parent.width
                spacing: 8

                Row {
                    spacing: 12
                    Rectangle {
                        width: 42; height: 42; radius: 21
                        color: Theme.primaryContainer
                        MaterialIcon { anchors.centerIn: parent; text: "smart_toy"; fill: 1; color: Theme.colOnPrimaryContainer }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        StyledText { text: "Agents"; font.pixelSize: 20; font.weight: Font.Bold }
                        StyledText { text: Agents.current ? Agents.current.name + " is your default" : "No agent yet"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                    }
                }

                // the drop-down console
                Rectangle {
                    width: parent.width; height: 56
                    radius: Theme.r(18)
                    color: dm.containsMouse ? Theme.secondaryContainer : Theme.surfaceContainerHigh
                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Ui.close(); Agents.dropdown() } }
                    Row {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        MaterialIcon { text: "vertical_align_bottom"; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                        Column {
                            StyledText { text: "Drop-down console"; font.pixelSize: 14; font.weight: Font.DemiBold }
                            StyledText { text: "Super + `  ·  slides down, keeps running when hidden"; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                        }
                    }
                    IconButton {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        size: 34; icon: "restart_alt"
                        onClicked: { Ui.close(); Agents.restartDropdown() }
                    }
                }

                StyledText { text: "Installed"; visible: win.installed.length > 0; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.primary; topPadding: 6; leftPadding: 4 }
                Repeater {
                    model: win.installed
                    Rectangle {
                        required property var modelData
                        width: col.width; height: 52
                        radius: Theme.r(16)
                        color: am.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true }
                        Row {
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            IconButton {
                                size: 34
                                icon: "star"
                                anchors.verticalCenter: parent.verticalCenter
                                onClicked: Agents.setDefault(modelData.id)
                                opacity: modelData.default ? 1 : 0.45
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                StyledText { text: modelData.name; font.pixelSize: 14; font.weight: Font.DemiBold; color: modelData.default ? Theme.primary : Theme.colOnSurface }
                                StyledText { text: modelData.default ? "Default · Super + G" : modelData.id; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                            }
                        }
                        Chip {
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            size: 32; icon: "terminal"; text: "Open"
                            onClicked: { Ui.close(); Agents.open(modelData.id) }
                        }
                    }
                }

                StyledText { text: "More agents"; visible: win.others.length > 0; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.primary; topPadding: 6; leftPadding: 4 }
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: win.others
                        Chip {
                            required property var modelData
                            size: 32; icon: "download"; text: modelData.name
                            onClicked: { Ui.pkgQuery = modelData.id; Ui.open("packages") }
                        }
                    }
                }
                StyledText {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: "Install opens the app search for that agent (repos and AUR). Sign in inside the agent the first time you open it."
                    font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                    topPadding: 4
                }
            }
        }
    }
}
