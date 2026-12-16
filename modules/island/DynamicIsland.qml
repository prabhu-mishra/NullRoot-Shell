import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../../config"
import "../../components"
import "../../services"

// Dynamic island: the clock in the middle of the bar grows into a pill
// for a moment when something happens (volume, brightness, a new song, quick
// toggles, the charger going in or out), then shrinks back into the clock.
// Top or bottom bar only; on a side bar the classic OSD shows instead.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    readonly property bool enabled_: Config.o.dynIsland && !Theme.barVertical
    readonly property bool atTop: Theme.barPosition === "top"
    readonly property bool notch: Config.o.barStyle === "notch"       // black, hanging from the edge like the notch
    readonly property color ink: notch ? "white" : Theme.colOnSurface
    readonly property color inkSoft: notch ? "#b8b8b8" : Theme.colOnSurfaceVariant
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-island"
    anchors { top: win.atTop; bottom: !win.atTop }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 520
    implicitHeight: Theme.barHeight + 110
    color: "transparent"
    visible: (enabled_ || kind === "power") && !Theme.barVertical && spring.shown && !LockState.locked
    mask: Region { item: pill }

    // ── what is showing ──
    property string kind: ""          // level | media | info | power
    property string icon: ""
    property string title: ""
    property string sub: ""
    property real level: 0
    property bool warn: false
    property string art: ""
    property bool bars: true
    property bool armed: false
    Timer { interval: 2500; running: true; onTriggered: win.armed = true }   // quiet at login
    Timer { id: hideTimer; onTriggered: spring.open = false }

    function show(k, data, ms) {
        if (!armed || LockState.locked) return
        if (k === "power" ? !Config.o.chargePop || Theme.barVertical : !enabled_) return
        if (k === "level" && kind === "power" && spring.open) return      // plugging in also dims or brightens some screens
        if (k === "level" && Ui.panel === "cc") return
        kind = k
        icon = data.icon ?? ""
        title = data.title ?? ""
        sub = data.sub ?? ""
        level = data.level ?? 0
        warn = data.warn ?? false
        art = data.art ?? ""
        bars = data.bars ?? true
        spring.open = true
        hideTimer.interval = ms ?? 1600
        hideTimer.restart()
        bump.restart()
    }

    // ── sources ──
    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }
    function volume() {
        const v = sink?.audio?.volume ?? 0, m = sink?.audio?.muted ?? false
        show("level", { icon: m || v === 0 ? "volume_off" : v < 0.5 ? "volume_down" : "volume_up",
                        title: m ? "Muted" : v > 1.005 ? "Boosted " + Math.round(v * 100) + "%" : "Volume", level: Math.min(1, v), warn: m }, 1400)
    }
    Connections {
        target: win.sink?.audio ?? null
        function onVolumeChanged() { win.volume() }
        function onMutedChanged() { win.volume() }
    }
    Connections {
        target: Brightness
        function onChanged() {
            const v = Brightness.value
            win.show("level", { icon: v < 0.34 ? "brightness_low" : v < 0.67 ? "brightness_medium" : "brightness_high", title: "Brightness", level: v }, 1400)
        }
    }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    property string lastTrack: ""
    Connections {
        target: win.player
        function onTrackTitleChanged() { win.song() }
    }
    onPlayerChanged: song()
    function song() {
        const p = player
        if (!p || !p.trackTitle) return
        const key = p.trackTitle + "|" + p.trackArtist
        if (key === lastTrack) return
        lastTrack = key
        show("media", { icon: "music_note", title: p.trackTitle, sub: p.trackArtist || p.identity, art: p.trackArtUrl }, 3800)
    }

    readonly property var battery: UPower.displayDevice
    // the charger went in or out. Not the battery's state: at 100% or at a charge
    // limit a plugged-in battery doesn't charge
    readonly property bool onBattery: UPower.onBattery
    onOnBatteryChanged: power(!onBattery)
    property bool plugged: false
    function power(inNow) {
        if (!battery?.isLaptopBattery) return
        plugged = inNow
        Battery.refresh()                  // the charge limit, for the line below
        show("power", {}, inNow ? 4200 : 2600)
    }
    Connections { target: Ui; function onChargePeek(plugged) { win.power(plugged) } }
    // live while it shows: the time to full arrives a moment after the plug
    readonly property real batLevel: battery && battery.energyCapacity > 0 ? Math.min(1, battery.energy / battery.energyCapacity) : 0
    readonly property bool batLow: !plugged && batLevel <= 0.2
    readonly property color batColor: batLow ? Theme.errorColor : plugged ? "#4cd964" : win.ink
    function span(secs) {
        const m = Math.max(1, Math.round(secs / 60))
        return m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "")
    }
    readonly property bool batFull: battery?.state === UPowerDeviceState.FullyCharged || batLevel >= 0.995
    // at the charge limit: plugged in, but it won't fill further
    readonly property bool batHeld: !batFull && battery?.state !== UPowerDeviceState.Charging
        && (battery?.state === UPowerDeviceState.PendingCharge || (Battery.limit < 100 && batLevel * 100 >= Battery.limit - 1))
    readonly property string batTitle: !plugged ? (batLow ? "Low battery" : "On battery") : batFull ? "Fully charged" : batHeld ? "Plugged in" : "Charging"
    readonly property string batSub: {
        if (!plugged) return battery?.timeToEmpty > 0 ? span(battery.timeToEmpty) + " left" : batLow ? "Plug in soon" : ""
        if (batFull) return "Running on the charger"
        if (batHeld) return Battery.limit < 100 ? "Held at " + Battery.limit + "% to last longer" : "Not charging right now"
        return battery?.timeToFull > 0 ? "Full in " + span(battery.timeToFull) : ""
    }

    Connections {
        target: Momo
        function onAlert(icon, title, sub) {
            win.show("media", { icon: icon, title: title, sub: sub ? "Momo · " + sub : "Momo", bars: false,
                                art: Qt.resolvedUrl("../companion/assets/expressions/happy.png") }, 4500)
        }
    }
    Connections {
        target: ClaudeWatch
        function onAlert(icon, title, sub) { win.show("info", { icon: icon, title: title, sub: sub, warn: icon === "front_hand", level: -1 }, 5000) }
    }
    Connections {
        target: Ui
        function onNotchSay(icon, title, sub, warn) { win.show("info", { icon: icon, title: title, sub: sub, warn: warn, level: -1 }, 5000) }
    }
    function toggled(icon, name, on) { show("info", { icon: icon, title: name, sub: on ? "On" : "Off", warn: false, level: on ? 1 : 0 }, 1500) }
    Connections { target: NightLight; function onActiveChanged() { win.toggled("nightlight", "Night light", NightLight.active) } }
    Connections { target: Idle; function onCaffeineChanged() { win.toggled("coffee", "Caffeine", Idle.caffeine) } }
    Connections { target: Notifs; function onDndChanged() { win.toggled(Notifs.dnd ? "do_not_disturb_on" : "notifications", "Do not disturb", Notifs.dnd) } }
    Connections { target: Capture; function onRecordingChanged() { win.toggled(Capture.recording ? "screen_record" : "stop_circle", "Screen recording", Capture.recording) } }

    component BatLabel: Row {
        property color tint
        spacing: 1
        MaterialIcon { visible: win.plugged; anchors.verticalCenter: parent.verticalCenter; text: "bolt"; fill: 1; size: 17; color: parent.tint }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(win.batLevel * 100) + "%"
            font.pixelSize: 15; font.weight: Font.Bold; font.features: { "tnum": 1 }
            color: parent.tint
        }
    }

    // ── the pill ──
    Springy { id: spring; overshoot: 1.4 }
    readonly property real v: spring.value
    readonly property size big: kind === "media" ? Qt.size(440, 76) : kind === "level" ? Qt.size(340, 48) : kind === "power" ? Qt.size(420, 72) : Qt.size(280, 48)
    readonly property size small: notch ? Qt.size(190, Theme.barHeight - 6) : Qt.size(150, Theme.barHeight - 8)
    // a small bounce when it updates while already open
    property real pop: 0
    SequentialAnimation { id: bump; NumberAnimation { target: win; property: "pop"; to: 1; duration: 90 } NumberAnimation { target: win; property: "pop"; to: 0; duration: 260; easing.type: Easing.OutBack } }

    Rectangle {
        id: pill
        width: win.small.width + (win.big.width - win.small.width) * win.v + win.pop * 10
        height: win.small.height + (win.big.height - win.small.height) * win.v
        x: (win.width - width) / 2
        y: win.notch ? 0 : win.atTop ? 4 : win.height - height - 4
        radius: Math.min(height / 2, Theme.r(28))
        topLeftRadius: win.notch ? 0 : radius
        topRightRadius: win.notch ? 0 : radius
        color: win.notch ? "black" : Theme.surfaceContainer
        opacity: Math.min(1, win.v * 3)
        border.width: win.notch ? 0 : 1
        border.color: Theme.withAlpha(win.kind === "power" ? win.batColor : win.warn ? Theme.errorColor : Theme.primary, 0.35)
        clip: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (win.kind === "power") Ui.openSettings("battery")
                else if (win.kind === "media" && !win.bars) Momo.openPanel("tasks")
                else if (win.kind === "media") Ui.open("cc")
                spring.open = false
            }
        }

        // the charger: what's happening on the left, a battery that fills on the right
        Item {
            id: powerBox
            anchors.fill: parent
            anchors.leftMargin: 24; anchors.rightMargin: 22
            visible: win.kind === "power"
            opacity: Math.max(0, (win.v - 0.55) / 0.45)
            // counts up from empty each time it opens
            property real fillTo: spring.open && win.kind === "power" ? win.batLevel : 0
            Behavior on fillTo { enabled: spring.open; NumberAnimation { duration: Theme.dur(win.plugged ? 1100 : 500); easing.type: Easing.OutCubic } }
            Column {
                anchors { left: parent.left; right: cell.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                spacing: 1
                StyledText {
                    width: parent.width; elide: Text.ElideRight
                    text: win.batTitle
                    font.pixelSize: 16; font.weight: Font.DemiBold; color: win.ink
                }
                StyledText { width: parent.width; visible: text !== ""; elide: Text.ElideRight; text: win.batSub; font.pixelSize: 12; font.weight: Font.Normal; color: win.inkSoft }
            }
            Item {
                id: cell
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 96; height: 36
                Rectangle {
                    id: shell_
                    width: 90; height: parent.height; radius: 12
                    color: Theme.withAlpha(win.batColor, 0.22)
                    // the number is light where the battery is empty, dark where it's filled
                    BatLabel { anchors.centerIn: parent; tint: win.ink }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        Rectangle {
                            width: parent.width * powerBox.fillTo; height: parent.height
                            color: win.batColor
                            clip: true
                            // a light runs through it while it charges
                            Rectangle {
                                id: shine
                                visible: win.plugged && Theme.animate
                                width: 26; height: parent.height
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: "transparent" }
                                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.45) }
                                    GradientStop { position: 1; color: "transparent" }
                                }
                                NumberAnimation on x { running: win.visible && shine.visible && powerBox.visible; from: -26; to: 96; duration: 1300; loops: Animation.Infinite }
                            }
                            BatLabel {
                                x: (shell_.width - width) / 2; y: (parent.height - height) / 2
                                tint: win.batLow ? Theme.colOnError : win.plugged ? "#10240f" : win.notch ? "black" : Theme.surfaceContainer
                            }
                        }
                    }
                }
                // the battery's tip
                Rectangle { anchors { left: shell_.right; leftMargin: 2; verticalCenter: parent.verticalCenter } width: 4; height: 13; radius: 2; color: Theme.withAlpha(win.batColor, win.batLevel >= 0.99 ? 1 : 0.4) }
            }
        }

        Item {
            visible: win.kind !== "power"
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 16
            opacity: Math.max(0, (win.v - 0.55) / 0.45)

            // art or icon
            ClippingRectangle {
                id: lead
                anchors.verticalCenter: parent.verticalCenter
                width: win.kind === "media" ? 52 : 30
                height: width
                radius: win.kind === "media" ? Theme.r(14) : width / 2
                color: win.warn ? Theme.withAlpha(Theme.errorColor, 0.2) : Theme.primaryContainer
                Image {
                    anchors.fill: parent
                    visible: win.kind === "media" && win.art !== "" && status === Image.Ready
                    source: win.kind === "media" ? win.art : ""
                    fillMode: Image.PreserveAspectCrop
                    verticalAlignment: win.bars ? Image.AlignVCenter : Image.AlignTop
                    asynchronous: true
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !(win.kind === "media" && win.art !== "")
                    text: win.icon; fill: 1; size: win.kind === "media" ? 26 : 18
                    color: win.warn ? Theme.errorColor : Theme.colOnPrimaryContainer
                }
            }

            // level: bar + percent
            Rectangle {
                visible: win.kind === "level"
                anchors.left: lead.right; anchors.leftMargin: 14; anchors.right: pct.left; anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                height: 8; radius: 4
                color: win.notch ? Qt.rgba(1, 1, 1, 0.15) : Theme.surfaceContainerHighest
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, win.level))
                    height: parent.height; radius: 4
                    color: win.warn ? Theme.errorColor : Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                }
            }
            StyledText {
                id: pct
                visible: win.kind === "level"
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: 40; horizontalAlignment: Text.AlignRight
                text: win.warn ? "Off" : Math.round(win.level * 100) + "%"
                font.pixelSize: 13; font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
                color: win.ink
            }

            // media / info: title + subtitle
            Column {
                visible: win.kind !== "level"
                anchors.left: lead.right; anchors.leftMargin: 12; anchors.right: tail.left; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                StyledText { width: parent.width; text: win.title; elide: Text.ElideRight; font.pixelSize: win.kind === "media" ? 15 : 13; font.weight: Font.DemiBold; color: win.ink }
                StyledText { width: parent.width; text: win.sub; elide: Text.ElideRight; font.pixelSize: 12; font.weight: Font.Normal; color: win.inkSoft; visible: text !== "" }
            }
            Item {
                id: tail
                visible: win.kind !== "level"
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: win.kind === "media" ? 34 : 14; height: 24
                // dancing bars for music
                Row {
                    visible: win.kind === "media" && win.bars
                    anchors.centerIn: parent
                    spacing: 3
                    Repeater {
                        model: 5
                        Rectangle {
                            required property int index
                            width: 4; radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.primary
                            height: 6
                            SequentialAnimation on height {
                                running: win.visible && win.kind === "media"
                                loops: Animation.Infinite
                                NumberAnimation { to: 8 + (index * 7) % 15; duration: 180 + index * 40; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 5; duration: 200 + index * 30; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
                // on/off dot for toggles
                Rectangle {
                    visible: win.kind === "info" && win.level >= 0
                    anchors.centerIn: parent
                    width: 10; height: 10; radius: 5
                    color: win.level > 0 ? Theme.primary : Theme.outline
                }
            }
        }
    }
}
