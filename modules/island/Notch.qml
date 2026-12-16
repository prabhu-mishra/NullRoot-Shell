import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../../config"
import "../../components"
import "../../services"
import "../bar/modules"

// The two bar types without a bar (Settings → Bar → Style):
//   notch:  a black notch hanging from the top edge
//   island: a floating pill below the top edge, in your colours
// Resting it shows the time, a dot for unread notifications and a bolt while
// charging; while music plays the cover and a live visualiser. Click it and
// it opens into the whole bar: workspaces, the player, battery,
// notifications, tray, Wi-Fi / sound, power. Pop-ups from the dynamic island
// grow out of the notch.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    readonly property bool notch: Config.o.barStyle === "notch"
    readonly property bool busy: {
        const m = Hyprland.monitors.values.find(x => x.name === win.screen?.name)
        const ws = m?.activeWorkspace
        return (ws?.toplevels?.values ?? []).some(t => t.lastIpcObject?.fullscreen > 0) || (ws?.hasFullscreen ?? false)
    }
    visible: Theme.barless && !LockState.locked && !busy

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-notch"
    WlrLayershell.keyboardFocus: opened || asking ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors.top: true
    exclusiveZone: Theme.barHeight            // windows keep the same room as with a bar
    implicitWidth: 680
    implicitHeight: 600
    color: "transparent"
    mask: Region { item: body }

    // ── colours: white on black for the notch, your theme for the island ──
    readonly property color fill: notch ? "black" : Theme.withAlpha(Theme.surfaceContainer, Math.max(0.92, Theme.panelOpacity))
    readonly property color ink: notch ? "white" : Theme.colOnSurface
    readonly property color inkSoft: notch ? "#b8b8b8" : Theme.colOnSurfaceVariant
    function glass(a) { return notch ? Qt.rgba(1, 1, 1, a) : Theme.withAlpha(Theme.colOnSurface, a) }

    // ── what it knows ──
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var playing: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property var player: playing ?? Mpris.players.values[0] ?? null
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: bat?.isLaptopBattery ?? false
    readonly property int pct: bat && bat.energyCapacity > 0 ? Math.round(bat.energy / bat.energyCapacity * 100) : 0
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging || bat?.state === UPowerDeviceState.FullyCharged
    readonly property bool full: bat?.state === UPowerDeviceState.FullyCharged
    readonly property int unread: Notifs.count
    function hm(secs) {
        const m = Math.round(secs / 60)
        return m < 60 ? m + " min" : Math.floor(m / 60) + " h " + (m % 60) + " min"
    }
    readonly property string batSub: !hasBattery ? "On mains power"
        : full ? "Fully charged"
        : charging ? (bat.timeToFull > 0 ? "Charging · full in " + hm(bat.timeToFull) : "Charging")
        : (bat.timeToEmpty > 0 ? hm(bat.timeToEmpty) + " left" : "On battery")

    // ── open / closed ──
    property bool opened: false
    property bool hovered: false
    onOpenedChanged: if (opened) leave.stop()
    onVisibleChanged: if (!visible) opened = false
    // a popup from the open notch (calendar, minimized windows) keeps it open; it folds once they close
    Timer { id: leave; interval: 1500; onTriggered: if (Ui.barPopups === 0) win.opened = false }
    // another panel (launcher, control centre, notifications) took over
    Connections {
        target: Ui
        function onPanelChanged() { if (Ui.panel !== "") win.opened = false }
        function onNotchTab(t) { if (win.visible && win.screen?.name === Hyprland.focusedMonitor?.name) { win.tab = t; win.opened = true } }
        function onBarPopupsChanged() { if (Ui.barPopups === 0 && win.opened && !win.hovered && !win.asking) leave.restart() }
        function onNotchToggle() { if (win.visible && win.screen?.name === Hyprland.focusedMonitor?.name) win.opened = !win.opened }
    }

    // Claude Code (services/ClaudeWatch.qml): a permission request opens the notch
    // on the screen you're on; a finished one peeks for a few seconds
    readonly property bool asking: ClaudeWatch.asks.length > 0 && win.screen?.name === Hyprland.focusedMonitor?.name
    property var peekEv: null
    Timer { id: peekTimer; interval: 5000; onTriggered: win.peekEv = null }
    Connections {
        target: ClaudeWatch
        function onPeek(kind, project, message) { win.peekEv = { kind: kind, project: project, message: message }; peekTimer.restart() }
    }
    property string tab: "home"                 // in the open notch: home | claude
    readonly property bool claudeOn: ClaudeWatch.sessions.length > 0

    readonly property string state_: asking ? "ask" : opened ? "open" : peekEv ? "peek" : playing ? "music" : "rest"
    readonly property real restH: Theme.barHeight - (notch ? 6 : 10)
    property real w: state_ === "open" ? openBox.width + 28 : state_ === "ask" ? askBox.width + 32
                   : (state_ === "music" ? (claudeOn ? 380 : 340) : state_ === "peek" ? 330 : claudeOn ? 300 : 210) + (hovered ? 16 : 0)
    property real h: state_ === "open" ? openBox.implicitHeight + 28 : state_ === "ask" ? askBox.implicitHeight + 32 : restH
    Behavior on w { NumberAnimation { duration: Theme.dur(460); easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
    Behavior on h { NumberAnimation { duration: Theme.dur(460); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
    readonly property real e: notch ? 10 : 0                       // the inward curves where the notch meets the edge
    readonly property real r: Math.min(h / 2, 30)

    Item {
        id: body
        width: win.w + win.e * 2
        height: win.h
        x: (win.width - width) / 2
        y: win.notch ? 0 : 5
        focus: win.opened
        Keys.onEscapePressed: win.opened = false

        // notch: flat top, curves into the edge, round bottom
        Shape {
            visible: win.notch
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "black"
                strokeWidth: 0; strokeColor: "transparent"
                startX: 0; startY: 0
                PathArc { x: win.e; y: win.e; radiusX: win.e; radiusY: win.e; direction: PathArc.Clockwise }
                PathLine { x: win.e; y: Math.max(win.e, win.h - win.r) }
                PathArc { x: win.e + win.r; y: win.h; radiusX: win.r; radiusY: win.r; direction: PathArc.Counterclockwise }
                PathLine { x: win.e + win.w - win.r; y: win.h }
                PathArc { x: win.e + win.w; y: Math.max(win.e, win.h - win.r); radiusX: win.r; radiusY: win.r; direction: PathArc.Counterclockwise }
                PathLine { x: win.e + win.w; y: win.e }
                PathArc { x: win.w + win.e * 2; y: 0; radiusX: win.e; radiusY: win.e; direction: PathArc.Clockwise }
                PathLine { x: 0; y: 0 }
            }
        }
        // island: a floating pill
        Rectangle {
            visible: !win.notch
            anchors.fill: parent
            radius: win.r
            color: win.fill
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.6)
        }

        HoverHandler {
            onHoveredChanged: {
                win.hovered = hovered
                if (hovered) leave.stop(); else if (win.opened && !win.asking) leave.restart()
            }
        }
        TapHandler {
            enabled: !win.opened && !win.asking
            onTapped: win.opened = true
        }

        Item {
            id: inside
            x: win.e; width: win.w; height: win.h
            clip: true

            // ── resting: time, a dot, a bolt ──
            Item {
                anchors.fill: parent
                opacity: win.state_ === "rest" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(180) } }
                Row {
                    x: 18; anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    StyledText { text: Fmt.time(clock.date); color: win.ink; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle { visible: win.unread > 0; width: 7; height: 7; radius: 4; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                }
                // Claude is open: Bit plays between the time and the battery, like the
                // visualiser does for music
                Item {
                    id: yard
                    visible: win.claudeOn
                    x: 74; width: parent.width - 74 - (win.hasBattery ? 62 : 16)
                    height: parent.height
                    ClaudePet {
                        id: mini
                        mood: ClaudeWatch.mood
                        tool: ClaudeWatch.tool
                        px: 1.6
                        y: (yard.height - height) / 2 - 1
                        x: (yard.width - width) / 2
                        property real facing: 1
                        transform: Scale { origin.x: mini.width / 2; xScale: mini.facing }
                        Behavior on x { NumberAnimation { id: stroll; duration: 1400; easing.type: Easing.InOutSine } }
                    }
                    // it wanders when Claude is just open; stays put while it works or asks
                    Timer {
                        running: yard.visible && win.state_ === "rest" && (ClaudeWatch.mood === "idle" || ClaudeWatch.mood === "happy")
                        interval: 1800 + Math.random() * 2200; repeat: true
                        onTriggered: {
                            const nx = Math.random() * Math.max(0, yard.width - mini.width)
                            mini.facing = nx < mini.x ? -1 : 1
                            stroll.duration = 400 + Math.abs(nx - mini.x) * 14
                            mini.x = nx
                        }
                    }
                    Connections {
                        target: ClaudeWatch
                        function onMoodChanged() { if (ClaudeWatch.mood !== "idle" && ClaudeWatch.mood !== "happy") { stroll.duration = 500; mini.x = (yard.width - mini.width) / 2 } }
                    }
                }
                Row {
                    visible: win.hasBattery
                    anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    MaterialIcon { text: win.charging ? "bolt" : win.pct <= 15 ? "battery_alert" : "battery_full"; fill: 1; size: 15
                        color: win.charging ? "#7bd88f" : win.pct <= 15 ? Theme.errorColor : win.ink; anchors.verticalCenter: parent.verticalCenter }
                    StyledText { text: win.pct; font.pixelSize: 11; font.weight: Font.DemiBold; color: win.ink; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            // ── music: cover and time left, visualiser right ──
            Item {
                anchors.fill: parent
                opacity: win.state_ === "music" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(220) } }
                ClippingRectangle {
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 24; height: 24; radius: 7
                    color: Theme.primaryContainer
                    Image { anchors.fill: parent; source: win.playing?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64) }
                    MaterialIcon { anchors.centerIn: parent; visible: !(win.playing?.trackArtUrl); text: "music_note"; size: 15; color: Theme.colOnPrimaryContainer }
                }
                ClaudePet {
                    visible: win.claudeOn
                    mood: ClaudeWatch.mood; tool: ClaudeWatch.tool; px: 1.4
                    // right after the time, however wide it is ("12:45 AM", 24-hour…)
                    x: musicTime.x + musicTime.width + 10; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -2
                }
                StyledText {
                    id: musicTime
                    x: 12 + 24 + 9; anchors.verticalCenter: parent.verticalCenter
                    text: Fmt.time(clock.date); color: win.ink
                    font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                }
                Visualiser {
                    anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                    count: 12; barW: 4; maxH: win.restH - 8; spacing: 3
                }
            }

            // ── peek: Claude finished / needs you ──
            Item {
                anchors.fill: parent
                opacity: win.state_ === "peek" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
                Row {
                    anchors.centerIn: parent
                    spacing: 10
                    ClaudePet {
                        mood: win.peekEv?.kind === "done" ? "happy" : "asking"; px: 1.7
                        anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -3
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (win.peekEv?.kind === "done" ? "Done" : "Needs you") + "  ·  " + (win.peekEv?.project ?? "")
                        color: win.ink; font.pixelSize: 13; font.weight: Font.DemiBold
                    }
                }
                TapHandler { onTapped: { win.tab = "claude"; win.opened = true } }
            }

            // ── ask: a Claude Code permission request ──
            ClaudeAsk {
                id: askBox
                x: 16; y: 16
                width: 540
                ask: ClaudeWatch.asks[0] ?? ({ rid: "", tool: "", input: {}, rules: [], suggestions: 0, project: "", time: Date.now() })
                more: Math.max(0, ClaudeWatch.asks.length - 1)
                ink: win.ink; inkSoft: win.inkSoft; panel: win.glass(0.08)
                opacity: win.state_ === "ask" ? 1 : 0
                enabled: win.asking
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(win.asking ? 260 : 120) } }
            }

            // ── open: the whole bar ──
            Column {
                id: openBox
                x: 14; y: 14
                width: 600
                spacing: 12
                opacity: win.state_ === "open" ? 1 : 0
                enabled: win.opened
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(win.opened ? 260 : 120) } }

                // tabs
                Row {
                    spacing: 6
                    Repeater {
                        model: [{ id: "home", icon: "home", name: "Home" }, { id: "claude", icon: "", name: "Claude" }]
                        Rectangle {
                            required property var modelData
                            readonly property bool cur: win.tab === modelData.id
                            width: tabRow.implicitWidth + 24; height: 32; radius: 16
                            color: cur ? Theme.primaryContainer : win.glass(tabHover.containsMouse ? 0.12 : 0.06)
                            Behavior on color { ColorAnimation { duration: Theme.dur(160) } }
                            Row {
                                id: tabRow
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialIcon { visible: modelData.icon !== ""; text: modelData.icon; size: 16; fill: cur ? 1 : 0; color: cur ? Theme.colOnPrimaryContainer : win.ink; anchors.verticalCenter: parent.verticalCenter }
                                ClaudePet { visible: modelData.icon === ""; mood: ClaudeWatch.mood === "idle" ? "idle" : ClaudeWatch.mood; px: 1.3; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -2 }
                                StyledText { text: modelData.name; color: cur ? Theme.colOnPrimaryContainer : win.ink; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: tabHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.tab = modelData.id }
                        }
                    }
                }

                ClaudeTab {
                    visible: win.tab === "claude"
                    width: parent.width
                    ink: win.ink; inkSoft: win.inkSoft; panel: win.glass(0.07)
                }

                Column {
                    id: homeCol
                    visible: win.tab === "home"
                    width: parent.width
                    spacing: 12

                // workspaces and the time
                Item {
                    width: parent.width; height: Math.max(startRow.height, timeCol.height)
                    Row {
                        id: startRow
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Start { visible: Config.o.barStart }
                        Workspaces { barScreen: win.screen }
                    }
                    // the time: click for the calendar and weather, like the clock island
                    Column {
                        id: timeCol
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        StyledText { anchors.right: parent.right; text: Fmt.time(clock.date); color: win.ink; font.pixelSize: 22; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                        StyledText { anchors.right: parent.right; text: Fmt.full(clock.date); color: win.inkSoft; font.pixelSize: 11 }
                    }
                    MouseArea {
                        anchors.fill: timeCol; anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: notchCal.open = !notchCal.open
                    }
                    CalendarPopup { id: notchCal; anchorItem: timeCol }
                }

                // battery and notifications
                Row {
                    width: parent.width
                    spacing: 10
                    Tile {
                        width: (parent.width - 10) / 2
                        onClicked: Ui.open("cc")
                        Item {
                            width: 44; height: 44
                            anchors.verticalCenter: parent.verticalCenter
                            WavyCircle {
                                anchors.fill: parent
                                wavy: win.charging
                                value: win.hasBattery ? win.pct / 100 : 1
                                thickness: 4
                                color: win.charging ? "#7bd88f" : win.pct <= 15 ? Theme.errorColor : Theme.primary
                                trackColor: win.glass(0.12)
                            }
                            MaterialIcon {
                                anchors.centerIn: parent
                                text: !win.hasBattery ? "power" : win.charging ? "bolt" : "battery_full"
                                fill: 1; size: 20
                                color: win.charging ? "#7bd88f" : win.ink
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 44 - 10
                            StyledText { text: win.hasBattery ? win.pct + "%" : "Plugged in"; color: win.ink; font.pixelSize: 18; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                            StyledText { width: parent.width; text: win.batSub; color: win.inkSoft; font.pixelSize: 11; elide: Text.ElideRight }
                        }
                    }
                    Tile {
                        width: (parent.width - 10) / 2
                        onClicked: Ui.open("notifs")
                        Rectangle {
                            width: 44; height: 44; radius: 22
                            anchors.verticalCenter: parent.verticalCenter
                            color: win.unread > 0 ? Theme.primaryContainer : win.glass(0.1)
                            MaterialIcon {
                                anchors.centerIn: parent
                                text: Notifs.dnd ? "do_not_disturb_on" : win.unread > 0 ? "notifications_unread" : "notifications"
                                fill: 1; size: 20
                                color: win.unread > 0 ? Theme.colOnPrimaryContainer : win.ink
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 44 - 10
                            StyledText { text: win.unread; color: win.ink; font.pixelSize: 18; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                            StyledText { width: parent.width; text: Notifs.dnd ? "Do not disturb is on" : win.unread === 1 ? "notification" : "notifications"; color: win.inkSoft; font.pixelSize: 11; elide: Text.ElideRight }
                        }
                    }
                }

                // the player
                Rectangle {
                    visible: win.player !== null
                    width: parent.width; height: 72
                    radius: 20
                    color: win.glass(0.07)
                    ClippingRectangle {
                        id: cover
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 52; height: 52; radius: 14
                        color: Theme.primaryContainer
                        Image { anchors.fill: parent; source: win.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(128, 128) }
                        MaterialIcon { anchors.centerIn: parent; visible: !(win.player?.trackArtUrl); text: "music_note"; size: 24; color: Theme.colOnPrimaryContainer }
                    }
                    Column {
                        anchors.left: cover.right; anchors.leftMargin: 12
                        anchors.right: controls.left; anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        StyledText { width: parent.width; text: win.player?.trackTitle || win.player?.identity || ""; color: win.ink; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        StyledText { width: parent.width; text: win.player?.trackArtist || win.player?.identity || ""; color: win.inkSoft; font.pixelSize: 11; elide: Text.ElideRight }
                        Visualiser { count: 32; barW: 3; maxH: 20; topPadding: 4 }
                    }
                    Row {
                        id: controls
                        anchors.right: parent.right; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Knob { icon: "skip_previous"; enabled: win.player?.canGoPrevious ?? false; onClicked: win.player.previous() }
                        Knob { icon: win.player?.isPlaying ? "pause" : "play_arrow"; big: true; onClicked: win.player.togglePlaying() }
                        Knob { icon: "skip_next"; enabled: win.player?.canGoNext ?? false; onClicked: win.player.next() }
                    }
                }

                // the rest of the bar
                Flow {
                    width: parent.width
                    spacing: 6
                    layoutDirection: Qt.RightToLeft
                    PowerIsland { visible: Config.o.barPower }
                    StatusIsland {}
                    NotifIsland { visible: Config.o.barNotifs }
                    PhoneIsland {}
                    UpdatesIsland {}
                    MomoTimerIsland {}
                    RecordIsland {}
                    Repeater {
                        model: Plugins.withPart("bar")
                        Loader {
                            id: part
                            required property var modelData
                            Component.onCompleted: setSource(Plugins.file(modelData, "bar"), { plugin: Plugins.api(modelData.id) })
                            onStatusChanged: if (status === Loader.Error) Plugins.markFailed(modelData.id, "bar")
                            PopupGuard { target: part.item }       // Esc / click-away for its popups
                        }
                    }
                    Tray { barWindow: win; visible: Config.o.barTray && hasItems }
                }
                }
            }
        }
    }

    // ── parts ──
    component Tile: Rectangle {
        id: tile
        signal clicked()
        default property alias content: row.data
        height: 72
        radius: 20
        color: win.glass(tm.pressed ? 0.14 : tm.containsMouse ? 0.1 : 0.07)
        Behavior on color { ColorAnimation { duration: 120 } }
        Row { id: row; x: 12; height: parent.height; width: parent.width - 24; spacing: 10 }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.clicked() }
    }
    component Knob: Rectangle {
        id: knob
        property string icon
        property bool big: false
        signal clicked()
        width: big ? 40 : 34; height: width; radius: width / 2
        opacity: enabled ? 1 : 0.35
        color: big ? win.ink : km.containsMouse ? win.glass(0.12) : "transparent"
        MaterialIcon { anchors.centerIn: parent; text: knob.icon; fill: 1; size: knob.big ? 24 : 20; color: knob.big ? (win.notch ? "black" : Theme.surfaceContainer) : win.ink }
        MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: knob.clicked() }
    }
    // cava's bars squeezed to a few; made-up bars if cava isn't installed
    component Visualiser: Row {
        id: vis
        property int count: 7
        property real barW: 3
        property real maxH: 18
        spacing: 2
        height: maxH
        Repeater {
            model: vis.count
            Rectangle {
                id: bar
                required property int index
                readonly property var src: WidgetData.bars
                readonly property real level: {
                    if (!src.length) return 0
                    const per = src.length / vis.count
                    let s = 0, n = 0
                    for (let i = Math.floor(index * per); i < Math.max(Math.floor(index * per) + 1, Math.floor((index + 1) * per)); i++) { s += src[i] ?? 0; n++ }
                    return Math.min(1, s / Math.max(1, n) * 1.3)
                }
                property real fake: 0.3
                SequentialAnimation on fake {
                    running: WidgetData.cavaMissing && win.playing !== null && win.visible
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.35 + ((bar.index * 37) % 60) / 100; duration: 220 + bar.index * 23; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.15; duration: 240 + bar.index * 17; easing.type: Easing.InOutSine }
                }
                width: vis.barW; radius: vis.barW / 2
                height: Math.max(3, vis.maxH * (WidgetData.cavaMissing ? fake : win.playing ? level : 0.1))
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.primary
                Behavior on height { enabled: !WidgetData.cavaMissing; NumberAnimation { duration: 70 } }
            }
        }
    }
}
