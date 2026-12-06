import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../../config"
import "../../components"
import "../../services"
import "../notifications"

// Control centre: drops from the top-right of the bar.
// Left: account, Wi-Fi / Bluetooth tiles (with their own pages), quick
// toggles, tall volume + brightness sliders beside the music, gauges.
// Right: notification history. Settings → Control centre hides parts.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-controlcenter"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)
    readonly property var battery: UPower.displayDevice
    readonly property string user: Quickshell.env("USER") ?? "user"

    // "main" | "wifi" | "bluetooth" | "phones" | "android" | "ports" | "sound" | "speedtest"  (Ui.ccPage so IPC can open a page)
    readonly property string page: Ui.ccPage

    PwObjectTracker { objects: [win.sink, win.source] }

    Springy {
        id: spring
        open: Ui.panel === "cc"
        onOpenChanged: {
            if (open) { Brightness.refresh(); Net.refresh(); card.forceActiveFocus() }
            else { Ui.ccPage = "main"; Ui.ccEdit = false }
        }
    }

    function screenshot() {
        Ui.close()
        Quickshell.execDetached(["sh", "-c",
            'sleep 0.4; d="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"; mkdir -p "$d"; ' +
            'f="$d/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"; ' +
            'g=$(slurp) && grim -g "$g" "$f" && notify-send -a NullRoot -i "$f" "Screenshot saved" "$f"'])
    }

    // Click-away catcher
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.18 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 24, 432)
        height: Math.min(parent.height - y - 12, mainCol.implicitHeight + 32)
        x: Theme.barPosition === "left" ? Theme.edgeInset("left") : parent.width - width - Theme.edgeInset("right")
        y: Theme.barPosition === "bottom" ? parent.height - height - Theme.edgeInset("bottom") : Theme.edgeInset("top")
        transformOrigin: Theme.barPosition === "bottom" ? Item.BottomRight : Theme.barPosition === "left" ? Item.TopLeft : Item.TopRight
        scale: 0.88 + 0.12 * spring.value
        opacity: Math.min(1, spring.value * 1.4)
        radius: Theme.radiusXL
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true
        Keys.onEscapePressed: { if (win.page !== "main") Ui.ccPage = "main"; else Ui.close() }

        MouseArea { anchors.fill: parent }

        // ─────────────── Left pane (main + sub pages) ───────────────
        Item {
            id: leftPane
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 16 }
            width: 400
            clip: true

            // the main page scrolls when the screen is too short for it
            Flickable {
                id: mainFlick
                width: parent.width
                height: parent.height
                contentHeight: mainCol.implicitHeight
                clip: true
                interactive: !Ui.ccEdit && contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                x: win.page === "main" ? 0 : -width * 0.3
                opacity: win.page === "main" ? 1 : 0
                visible: opacity > 0
                Behavior on x { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: Theme.dur(220) } }
                onVisibleChanged: if (visible) contentY = 0

            Column {
                id: mainCol
                width: parent.width
                spacing: 12

                // Account row
                Item {
                    width: parent.width
                    height: 48
                    Rectangle {
                        id: avatar
                        width: 44; height: 44; radius: 22
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.primaryContainer
                        StyledText {
                            anchors.centerIn: parent
                            text: win.user.charAt(0).toUpperCase()
                            font.pixelSize: 20; font.weight: Font.Bold
                            color: Theme.colOnPrimaryContainer
                        }
                    }
                    Column {
                        anchors { left: avatar.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        StyledText { text: win.user; font.pixelSize: 16; font.weight: Font.DemiBold }
                        StyledText { text: SysStats.uptime; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                    }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        IconButton { icon: Ui.ccEdit ? "check" : "edit"; style: Ui.ccEdit ? "filled" : "tonal"; onClicked: Ui.ccEdit = !Ui.ccEdit }
                        IconButton { icon: "settings"; style: "tonal"; onClicked: Ui.openSettings("") }
                        IconButton { icon: "lock"; style: "tonal"; onClicked: LockState.lock() }
                        IconButton { icon: "power_settings_new"; style: "filled"; onClicked: Ui.open("session") }
                    }
                }

                // Big tiles
                Row {
                    width: parent.width
                    spacing: 8
                    BigTile {
                        width: (parent.width - 8) / 2
                        icon: Net.kind === "ethernet" ? "lan" : Net.wifiEnabled ? Net.icon : "wifi_off"
                        label: Net.kind === "ethernet" ? "Ethernet" : "Wi-Fi"
                        sub: !Net.wifiEnabled ? "Off" : Net.kind === "none" ? "Not connected" : Net.name
                        active: Net.wifiEnabled || Net.kind === "ethernet"
                        onClicked: Net.setWifi(!Net.wifiEnabled)
                        onExpand: Ui.ccPage = "wifi"
                    }
                    BigTile {
                        width: (parent.width - 8) / 2
                        icon: win.btConnected.length ? "bluetooth_connected" : win.bt?.enabled ? "bluetooth" : "bluetooth_disabled"
                        label: "Bluetooth"
                        // like Wi-Fi: the connected device's name (and battery), else "Not connected"
                        sub: !win.bt ? "No adapter" : !win.bt.enabled ? "Off"
                             : win.btConnected.length
                               ? win.btConnected[0].name
                                 + (win.btConnected[0].batteryAvailable ? " · " + Math.round(win.btConnected[0].battery * 100) + "%" : "")
                                 + (win.btConnected.length > 1 ? " +" + (win.btConnected.length - 1) : "")
                               : "Not connected"
                        active: win.bt?.enabled ?? false
                        onClicked: if (win.bt) win.bt.enabled = !win.bt.enabled
                        onExpand: Ui.ccPage = "bluetooth"
                    }
                }

                // Round quick toggles, five per row. Pencil: edit mode (drag to
                // reorder, × to remove, + chips to add back).
                Grid {
                    id: toggleGrid
                    width: parent.width
                    columns: 5
                    rowSpacing: 10
                    columnSpacing: (width - 5 * 68) / 4
                    move: Transition { NumberAnimation { properties: "x,y"; duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                    Repeater {
                        model: QuickToggles.order
                        Item {
                            id: slot
                            required property string modelData
                            required property int index
                            width: 68; height: 78
                            z: dragArea.drag.active ? 10 : 1
                            RoundToggle {
                                id: tog
                                icon: QuickToggles.icon(slot.modelData)
                                label: QuickToggles.label(slot.modelData)
                                active: QuickToggles.active(slot.modelData)
                                onClicked: QuickToggles.run(slot.modelData)
                                SequentialAnimation on rotation {
                                    running: Ui.ccEdit && !dragArea.drag.active
                                    loops: Animation.Infinite
                                    alwaysRunToEnd: true
                                    NumberAnimation { to: 2; duration: 140 }
                                    NumberAnimation { to: -2; duration: 280 }
                                    NumberAnimation { to: 0; duration: 140 }
                                }
                            }
                            MouseArea {
                                id: dragArea
                                anchors.fill: parent
                                visible: Ui.ccEdit
                                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                drag.target: tog
                                drag.threshold: 2
                                onReleased: {
                                    const stepX = 68 + toggleGrid.columnSpacing, stepY = 78 + toggleGrid.rowSpacing
                                    const col = Math.max(0, Math.min(4, Math.round((slot.x + tog.x) / stepX)))
                                    const row = Math.max(0, Math.round((slot.y + tog.y) / stepY))
                                    tog.x = 0; tog.y = 0
                                    const to = Math.min(QuickToggles.order.length - 1, row * 5 + col)
                                    if (to !== slot.index) QuickToggles.move(slot.modelData, to)
                                }
                            }
                            Rectangle {
                                visible: Ui.ccEdit && !dragArea.drag.active
                                x: tog.x + 46; y: tog.y - 4
                                width: 22; height: 22; radius: 11
                                color: Theme.errorColor
                                MaterialIcon { anchors.centerIn: parent; text: "close"; size: 14; color: Theme.colOnError }
                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: QuickToggles.remove(slot.modelData) }
                            }
                        }
                    }
                }
                // edit mode: the toggles you can add back
                Column {
                    visible: Ui.ccEdit
                    width: parent.width
                    spacing: 8
                    StyledText {
                        text: QuickToggles.hidden.length ? "Tap to add" : "Every toggle is already shown"
                        font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                    }
                    Flow {
                        width: parent.width
                        spacing: 6
                        Repeater {
                            model: QuickToggles.hidden
                            Chip { required property var modelData; size: 32; icon: modelData.icon; text: modelData.name; onClicked: QuickToggles.add(modelData.id) }
                        }
                    }
                    Row {
                        spacing: 6
                        Chip { size: 32; icon: "restart_alt"; text: "Reset"; onClicked: QuickToggles.reset() }
                        Chip { size: 32; icon: "check"; text: "Done"; filled: true; onClicked: Ui.ccEdit = false }
                    }
                }

                // Plugin quick toggles
                Flow {
                    visible: Plugins.withPart("controlCenter").length > 0
                    width: parent.width
                    spacing: (width - 5 * 68) / 4
                    Repeater {
                        model: Plugins.withPart("controlCenter")
                        Loader {
                            required property var modelData
                            Component.onCompleted: setSource(Plugins.file(modelData, "controlCenter"), { plugin: Plugins.api(modelData.id) })
                            onStatusChanged: if (status === Loader.Error) Plugins.markFailed(modelData.id, "controlCenter")
                        }
                    }
                }

                // Music + standing sliders, or lying sliders without music
                Row {
                    visible: Config.o.ccMedia
                    width: parent.width
                    height: 168
                    spacing: 8
                    CcMedia {
                        width: parent.width - 2 * 64 - 16
                        height: parent.height
                    }
                    StandingSlider {
                        height: parent.height
                        icon: (win.sink?.audio?.muted ?? false) ? "volume_off" : "volume_up"
                        value: win.sink?.audio?.volume ?? 0
                        onMoved: v => { if (win.sink?.audio) { win.sink.audio.muted = false; win.sink.audio.volume = v } }
                        onIconClicked: if (win.sink?.audio) win.sink.audio.muted = !win.sink.audio.muted
                    }
                    StandingSlider {
                        height: parent.height
                        icon: "light_mode"
                        accent: Theme.tertiary
                        onAccent: Theme.colOnTertiary
                        value: Brightness.value
                        onMoved: v => Brightness.set(v)
                    }
                }
                M3Slider {
                    visible: !Config.o.ccMedia
                    width: parent.width
                    icon: (win.sink?.audio?.muted ?? false) ? "volume_off" : "volume_up"
                    value: win.sink?.audio?.volume ?? 0
                    onMoved: v => { if (win.sink?.audio) { win.sink.audio.muted = false; win.sink.audio.volume = v } }
                }
                M3Slider {
                    visible: !Config.o.ccMedia
                    width: parent.width
                    icon: "light_mode"
                    value: Brightness.value
                    onMoved: v => Brightness.set(v)
                }

                // Sound: current output + apps playing → Sound page
                Rectangle {
                    id: soundRow
                    width: parent.width
                    height: 48
                    radius: Theme.r(18)
                    color: soundMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    Behavior on color { ColorAnimation { duration: Theme.durShort } }
                    readonly property int apps: Audio.players.length
                    MaterialIcon {
                        id: soundIc
                        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                        text: Audio.deviceIcon(Audio.sink, false)
                        color: Theme.primary
                    }
                    StyledText {
                        anchors { left: soundIc.right; leftMargin: 12; right: soundMore.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: Audio.deviceName(Audio.sink) + (soundRow.apps ? "  ·  " + soundRow.apps + (soundRow.apps === 1 ? " app playing" : " apps playing") : "")
                        elide: Text.ElideRight
                        font.pixelSize: 13
                    }
                    Row {
                        id: soundMore
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        StyledText { anchors.verticalCenter: parent.verticalCenter; text: "Mixer"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                        MaterialIcon { text: "chevron_right"; color: Theme.colOnSurfaceVariant }
                    }
                    MouseArea { id: soundMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.ccPage = "sound" }
                }

                // System gauges
                Rectangle {
                    visible: Config.o.ccGauges
                    width: parent.width
                    height: 108
                    radius: Theme.r(24)
                    color: Theme.surfaceContainerHigh
                    Row {
                        anchors.centerIn: parent
                        spacing: 22
                        CircleGauge { value: SysStats.cpu; icon: "memory"; label: "CPU" }
                        CircleGauge { value: SysStats.mem; icon: "memory_alt"; label: "RAM"; accent: Theme.tertiary }
                        CircleGauge { value: SysStats.disk; icon: "hard_drive"; label: "Disk"; accent: Theme.secondary }
                        CircleGauge {
                            visible: win.battery.isLaptopBattery
                            value: win.battery.energyCapacity > 0 ? win.battery.energy / win.battery.energyCapacity : 0
                            icon: win.battery.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_full"
                            label: "Battery"
                            accent: value < 0.15 ? Theme.errorColor : Theme.primary
                        }
                    }
                }

                // Notifications live in their own panel (bell in the bar, Super+Shift+N)
                Rectangle {
                    width: parent.width
                    height: 56
                    radius: Theme.r(20)
                    color: notifMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    MaterialIcon {
                        id: notifIc
                        anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                        text: Notifs.dnd ? "notifications_off" : Notifs.count > 0 ? "notifications_unread" : "notifications"
                        fill: 1
                        color: Notifs.count > 0 ? Theme.primary : Theme.colOnSurfaceVariant
                    }
                    Column {
                        anchors { left: notifIc.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
                        StyledText { text: "Notifications"; font.pixelSize: 14; font.weight: Font.DemiBold }
                        StyledText {
                            text: (Notifs.count === 0 ? "You're all caught up" : Notifs.count + " waiting") + (Notifs.dnd ? " · silent" : "")
                            font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                        }
                    }
                    MaterialIcon { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "chevron_right"; color: Theme.colOnSurfaceVariant }
                    MouseArea { id: notifMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.open("notifs") }
                }
            }
            }

            // Sub pages slide in from the right
            WifiPage {
                width: parent.width
                height: parent.height
                x: win.page === "wifi" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "main"
            }
            SpeedPage {
                width: parent.width
                height: parent.height
                x: win.page === "speedtest" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "wifi"
            }
            SoundPage {
                width: parent.width
                height: parent.height
                x: win.page === "sound" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "main"
            }
            PhonePage {
                width: parent.width
                height: parent.height
                x: win.page === "phones" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "main"
            }
            AndroidPage {
                width: parent.width
                height: parent.height
                x: win.page === "android" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "main"
            }
            PortsPage {
                width: parent.width
                height: parent.height
                x: win.page === "ports" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "main"
            }
            BluetoothPage {
                width: parent.width
                height: parent.height
                x: win.page === "bluetooth" ? 0 : width
                visible: x < width
                Behavior on x { NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                onBack: Ui.ccPage = "main"
            }
        }
    }
}
