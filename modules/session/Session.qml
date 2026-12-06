import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Session screen: big M3 Expressive shaped buttons.
//   ←/→ select · Enter confirm · L/S/E/R/P shortcuts · Esc close
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-session"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    property int selected: 0
    readonly property string user: Quickshell.env("USER") ?? "user"
    readonly property var actions: [
        { key: Qt.Key_L, icon: "lock",               label: "Lock",      lobes: 6,  depth: 0.12 },
        { key: Qt.Key_S, icon: "bedtime",            label: "Sleep",     lobes: 4,  depth: 0.16 },
        { key: Qt.Key_E, icon: "logout",             label: "Log out",   lobes: 9,  depth: 0.08 },
        { key: Qt.Key_R, icon: "restart_alt",        label: "Restart",   lobes: 12, depth: 0.07 },
        { key: Qt.Key_P, icon: "power_settings_new", label: "Shut down", lobes: 8,  depth: 0.11 }
    ]

    function run(i) {
        Ui.close()
        switch (i) {
        case 0: LockState.lock(); break
        case 1: LockState.lock(); suspendTimer.start(); break
        case 2: Hypr.exit(); break
        case 3: Quickshell.execDetached(["systemctl", "reboot"]); break
        case 4: Quickshell.execDetached(["systemctl", "poweroff"]); break
        }
    }
    Timer { id: suspendTimer; interval: 600; onTriggered: Quickshell.execDetached(["systemctl", "suspend"]) }

    Springy {
        id: spring
        open: Ui.panel === "session"
        onOpenChanged: if (open) { win.selected = 0; content.forceActiveFocus() }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceContainerLowest
        opacity: 0.82 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Item {
        id: content
        anchors.fill: parent
        focus: true
        opacity: Math.min(1, spring.value)
        scale: 0.85 + 0.15 * spring.value

        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) Ui.close()
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_H) win.selected = (win.selected + 4) % 5
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) win.selected = (win.selected + 1) % 5
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) win.run(win.selected)
            else {
                const i = win.actions.findIndex(a => a.key === e.key)
                if (i < 0) return
                win.run(i)
            }
            e.accepted = true
        }

        Column {
            anchors.centerIn: parent
            spacing: 36

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "See you soon, " + win.user
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: SysStats.uptime
                    color: Theme.colOnSurfaceVariant
                    font.weight: Font.Normal
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 24

                Repeater {
                    model: win.actions

                    Item {
                        id: btn
                        required property var modelData
                        required property int index
                        readonly property bool active: win.selected === index
                        width: 120
                        height: 160

                        // staggered spring entrance
                        property real enter: 0
                        Connections {
                            target: spring
                            function onOpenChanged() {
                                if (spring.open) { btn.enter = 0; stagger.restart() }
                            }
                        }
                        SequentialAnimation {
                            id: stagger
                            PauseAnimation { duration: btn.index * 45 }
                            NumberAnimation { target: btn; property: "enter"; to: 1; duration: Theme.dur(600); easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                        }

                        ExpressiveShape {
                            id: shape
                            width: 112; height: 112
                            anchors.horizontalCenter: parent.horizontalCenter
                            lobes: btn.modelData.lobes
                            depth: btn.active ? btn.modelData.depth * 1.6 : btn.modelData.depth
                            color: btn.active ? (btn.index === 4 ? Theme.errorColor : Theme.primary) : Theme.surfaceContainerHigh
                            scale: btn.enter * (mouse.pressed ? 0.9 : btn.active ? 1.08 : 1)
                            rotation: btn.active ? 360 / btn.modelData.lobes / 2 : 0
                            Behavior on depth { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
                            Behavior on scale { NumberAnimation { duration: Theme.dur(350); easing.type: Easing.OutBack; easing.overshoot: 2 } }
                            Behavior on rotation { NumberAnimation { duration: Theme.dur(600); easing.type: Easing.OutBack } }

                            MaterialIcon {
                                anchors.centerIn: parent
                                rotation: -shape.rotation
                                text: btn.modelData.icon
                                size: 40
                                fill: btn.active ? 1 : 0
                                color: btn.active ? (btn.index === 4 ? Theme.colOnError : Theme.colOnPrimary) : Theme.colOnSurface
                            }
                        }
                        StyledText {
                            anchors { horizontalCenter: parent.horizontalCenter; top: shape.bottom; topMargin: 14 }
                            text: btn.modelData.label
                            font.pixelSize: 15
                            color: btn.active ? Theme.colOnSurface : Theme.colOnSurfaceVariant
                            opacity: btn.enter
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.selected = btn.index
                            onClicked: win.run(btn.index)
                        }
                    }
                }
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "←/→ choose  ·  Enter confirm  ·  Esc cancel"
                color: Theme.outline
                font.pixelSize: 12
                font.weight: Font.Normal
            }
        }
    }
}
