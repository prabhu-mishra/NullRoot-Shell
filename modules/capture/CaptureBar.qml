import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Capture bar (Print): screenshot a region, a window or the screen, or
// record. 1–5 pick, Esc closes.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-capture"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    Springy { id: spring; open: Ui.panel === "capture"; onOpenChanged: if (open) bar.forceActiveFocus() }

    readonly property var actions: [
        { icon: "screenshot_region", label: "Region", run: () => Capture.shot("region", edit.on) },
        { icon: "select_window", label: "Window", run: () => Capture.shot("window", edit.on) },
        { icon: "fullscreen", label: "Screen", run: () => Capture.shot("screen", edit.on) },
        { icon: "screen_record", label: "Record area", rec: true, run: () => Capture.record("region") },
        { icon: "videocam", label: "Record screen", rec: true, run: () => Capture.record("screen") }
    ]

    MouseArea { anchors.fill: parent; onClicked: Ui.close() }

    Rectangle {
        id: bar
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 40 + (1 - spring.value) * 40
        opacity: Math.min(1, spring.value * 1.4)
        width: row.implicitWidth + 24
        height: 92
        radius: Theme.r(28)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true
        Keys.onEscapePressed: Ui.close()
        Keys.onPressed: e => { const n = e.key - Qt.Key_1; if (n >= 0 && n < win.actions.length) { win.actions[n].run(); e.accepted = true } }
        MouseArea { anchors.fill: parent }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: win.actions
                Rectangle {
                    id: act
                    required property var modelData
                    required property int index
                    width: 84; height: 72
                    radius: Theme.r(20)
                    color: m.containsMouse ? (modelData.rec ? Theme.withAlpha(Theme.errorColor, 0.18) : Theme.secondaryContainer) : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durShort } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 4
                        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: act.modelData.icon; size: 26; color: act.modelData.rec ? Theme.errorColor : Theme.primary }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: act.modelData.label; font.pixelSize: 11 }
                    }
                    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: act.modelData.run() }
                }
            }
            Rectangle { width: 1; height: 56; anchors.verticalCenter: parent.verticalCenter; color: Theme.outlineVariant }
            // options
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Row {
                    spacing: 4
                    MaterialIcon { anchors.verticalCenter: parent.verticalCenter; text: "timer"; size: 18; color: Theme.colOnSurfaceVariant }
                    Repeater {
                        model: [0, 3, 5]
                        Chip { required property int modelData; size: 28; text: modelData ? modelData + "s" : "Now"; selected: Capture.delay === modelData; onClicked: Capture.delay = modelData }
                    }
                }
                Row {
                    spacing: 4
                    Chip { id: edit; property bool on: false; visible: Capture.canEdit; size: 28; icon: "draw"; text: "Mark up"; selected: on; onClicked: on = !on }
                    Chip { size: 28; icon: Config.o.recordAudio ? "mic" : "mic_off"; text: "Sound"; selected: Config.o.recordAudio; onClicked: Config.set("recordAudio", !Config.o.recordAudio) }
                }
            }
        }
    }
}
