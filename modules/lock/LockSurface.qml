import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Widgets
import "../../config"
import "../../components"
import "../../services"

// What you see while locked: blurred wallpaper, greeting, big two-tone
// clock, weather, a music card with controls, how many notifications are
// waiting (never their text), the password field, and sleep / power off.
// Shakes on a wrong password.
Item {
    id: root
    anchors.fill: parent

    readonly property string user: Quickshell.env("USER") ?? "user"
    // shapes for the password characters, shuffled each lock
    readonly property var dotShapes: {
        const a = ["cookie9", "clover4", "sunny", "pentagon", "softburst", "flower", "pill", "cookie4", "gem", "clover8", "triangle", "hexagon", "oval", "diamond"]
        for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]] }
        return a
    }
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property string greeting: {
        const h = clock.date.getHours()
        return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening"
    }
    // notifications that came in, by app (names only)
    readonly property var notifApps: [...new Set(Notifs.list.map(n => n.appName || "App"))]
    readonly property var battery: UPower.displayDevice
    property real intro: 0
    Component.onCompleted: { introAnim.start(); field.forceActiveFocus() }
    NumberAnimation on intro { id: introAnim; running: false; to: 1; duration: Theme.dur(900); easing.type: Easing.OutBack; easing.overshoot: 1.2 }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Image {
        id: wall
        anchors.fill: parent
        source: "file://" + Wallpapers.still
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.1
        brightness: -0.1
    }
    Rectangle { anchors.fill: parent; color: Theme.withAlpha(Theme.surface, 0.45) }

    // Top-right status
    // Top-left greeting
    StyledText {
        anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 28
        opacity: Math.min(1, root.intro)
        text: root.greeting + ", " + root.user.charAt(0).toUpperCase() + root.user.slice(1)
        font.pixelSize: 17; font.weight: Font.Medium
    }
    MaterialIcon {
        anchors.top: parent.top; anchors.right: batteryRow.visible ? batteryRow.left : parent.right
        anchors.topMargin: 24; anchors.rightMargin: batteryRow.visible ? 18 : 24
        text: Net.icon
        color: Theme.colOnSurface
    }
    Row {
        id: batteryRow
        anchors { top: parent.top; right: parent.right; margins: 24 }
        spacing: 8
        visible: root.battery.isLaptopBattery
        MaterialIcon {
            text: root.battery.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_full"
            fill: 1
            color: Theme.colOnSurface
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.battery.energyCapacity > 0 ? root.battery.energy / root.battery.energyCapacity * 100 : 0) + "%"
            font.pixelSize: 15
        }
    }

    // Two-tone clock
    Column {
        id: clockCol
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.12 + (1 - root.intro) * 60
        opacity: Math.min(1, root.intro)
        scale: 0.9 + 0.1 * root.intro
        spacing: -40

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, Config.o.clock24h ? "hh" : "h")
            font.family: Theme.fontFamily
            font.pixelSize: 150
            font.weight: Font.Black
            color: Theme.primary
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "mm")
            font.family: Theme.fontFamily
            font.pixelSize: 150
            font.weight: Font.Black
            color: Theme.tertiary
        }
    }
    StyledText {
        id: dateText
        anchors { horizontalCenter: parent.horizontalCenter; top: clockCol.bottom; topMargin: 8 }
        opacity: Math.min(1, root.intro)
        text: Fmt.long(clock.date)
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    // Weather
    Row {
        id: weatherRow
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: dateText.bottom; anchors.topMargin: 10
        visible: Config.o.lockWeather && Weather.ready
        opacity: Math.min(1, root.intro)
        spacing: 8
        MaterialIcon { anchors.verticalCenter: parent.verticalCenter; text: Weather.ready ? Weather.icon(Weather.now.code, Weather.now.isDay) : ""; color: Theme.primary; fill: 1 }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Weather.ready ? Math.round(Weather.now.temp) + Weather.unit + "  ·  " + Weather.words(Weather.now.code) + "  ·  " + Config.o.weatherPlace.split(",")[0] : ""
            font.pixelSize: 15; font.weight: Font.Normal
        }
    }

    // Music card with controls
    Rectangle {
        id: mediaCard
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: weatherRow.visible ? weatherRow.bottom : dateText.bottom; anchors.topMargin: 22
        visible: Config.o.lockMedia && root.player !== null && (root.player.trackTitle ?? "") !== ""
        opacity: Math.min(1, root.intro)
        width: 420; height: 104
        radius: Theme.r(26)
        color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.85)
        // MPRIS doesn't push the position: ask for it while playing
        Timer { interval: 1000; repeat: true; running: mediaCard.visible && (root.player?.isPlaying ?? false); onTriggered: root.player.positionChanged() }
        ClippingRectangle {
            id: lockArt
            x: 12; anchors.verticalCenter: parent.verticalCenter
            width: 80; height: 80; radius: Theme.r(18)
            color: Theme.primaryContainer
            MaterialIcon { anchors.centerIn: parent; text: "music_note"; size: 32; color: Theme.colOnPrimaryContainer; visible: artImg.status !== Image.Ready }
            Image { id: artImg; anchors.fill: parent; source: root.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        Column {
            anchors.left: lockArt.right; anchors.leftMargin: 14; anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            StyledText { width: parent.width; text: root.player?.trackTitle ?? ""; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold }
            StyledText { width: parent.width; text: root.player?.trackArtist || root.player?.identity || ""; elide: Text.ElideRight; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
            Row {
                spacing: 6
                IconButton { size: 32; icon: "skip_previous"; enabled_: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
                IconButton { size: 32; style: "filled"; icon: root.player?.isPlaying ? "pause" : "play_arrow"; onClicked: root.player.togglePlaying() }
                IconButton { size: 32; icon: "skip_next"; enabled_: root.player?.canGoNext ?? false; onClicked: root.player.next() }
                WavyProgress {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150
                    visible: (root.player?.length ?? 0) > 0
                    wavy: root.player?.isPlaying ?? false
                    value: Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))
                }
            }
        }
    }

    // Waiting notifications: how many and from which apps, never what they say
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: mediaCard.visible ? mediaCard.bottom : weatherRow.visible ? weatherRow.bottom : dateText.bottom
        anchors.topMargin: 14
        visible: Config.o.lockNotifs && Notifs.count > 0
        opacity: Math.min(1, root.intro)
        height: 36
        width: Math.min(460, notifRow.implicitWidth + 28)
        radius: 18
        color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.85)
        Row {
            id: notifRow
            anchors.centerIn: parent
            spacing: 8
            MaterialIcon { anchors.verticalCenter: parent.verticalCenter; text: "notifications"; fill: 1; size: 18; color: Theme.primary }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 400); elide: Text.ElideRight
                text: Notifs.count + (Notifs.count === 1 ? " notification" : " notifications") + "  ·  " + root.notifApps.slice(0, 4).join(", ") + (root.notifApps.length > 4 ? "…" : "")
                font.pixelSize: 13
            }
        }
    }

    // ── widgets, wherever you put them (Settings → Lock screen → Edit layout) ──
    // In the preview's edit mode (never on the real lock) they can be dragged,
    // resized, given another look or taken off.
    readonly property bool editing: Ui.lockEdit && Ui.lockPreview && !LockState.locked
    Item {
        id: widgetLayer
        anchors.fill: parent
        z: root.editing ? 5 : 0
        Repeater {
            // weather and sun need a place; without one they'd only say so
            model: Widgets.lockItems.filter(w => Weather.ready || !["weather", "sun"].includes(w.type))
            Item {
                id: slot
                required property var modelData
                required property int index
                readonly property var w: modelData
                readonly property real sc: Math.max(0.5, Math.min(2, w.size ?? 1))
                readonly property real fw: face.item ? face.item.implicitWidth : 0
                readonly property real fh: face.item ? face.item.implicitHeight : 0
                width: fw * sc
                height: fh * sc
                // its middle at (x, y) of the screen, kept on screen
                x: Math.max(8, Math.min(widgetLayer.width - width - 8, w.x * widgetLayer.width - width / 2))
                y: Math.max(8, Math.min(widgetLayer.height - height - 8, w.y * widgetLayer.height - height / 2))
                opacity: Math.min(1, root.intro)
                transform: Translate { x: (1 - root.intro) * (slot.w.x < 0.5 ? -60 : 60) * (1 + slot.index * 0.4) }

                Loader {
                    id: face
                    scale: slot.sc
                    transformOrigin: Item.TopLeft
                    enabled: false                  // to look at; nothing to press while locked
                    readonly property string pluginId: slot.w.type.startsWith("plugin:") ? slot.w.type.slice(7) : ""
                    Component.onCompleted: {
                        if (pluginId) { if (Plugins.isEnabled(pluginId)) setSource(Plugins.file(Plugins.find(pluginId), "desktop"), { plugin: Plugins.api(pluginId) }) }
                        else if (Widgets.faceFiles[slot.w.type]) {
                            // NoteFace needs its widget when it's made; the others get it in onLoaded
                            const face = Widgets.faceFiles[slot.w.type]
                            const init = { style: slot.w.style }
                            if (face === "NoteFace") init.widget = Widgets.lockData(slot.w)
                            setSource("../widgets/faces/" + face + ".qml", init)
                        }
                    }
                    onLoaded: {
                        if (pluginId) return
                        if (item.hasOwnProperty("style")) item.style = Qt.binding(() => slot.w.style)
                        if (item.hasOwnProperty("widget")) item.widget = Qt.binding(() => Widgets.lockData(slot.w))
                    }
                }

                // edit mode: drag it, and a little bar under it
                Rectangle {
                    visible: root.editing
                    anchors.fill: parent
                    anchors.margins: -6
                    radius: Theme.r(22)
                    color: mover.containsMouse || mover.drag.active ? Theme.withAlpha(Theme.primary, 0.1) : "transparent"
                    border.width: 2
                    border.color: mover.drag.active ? Theme.primary : Theme.withAlpha(Theme.primary, 0.55)
                }
                MouseArea {
                    id: mover
                    anchors.fill: parent
                    visible: root.editing
                    hoverEnabled: true
                    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target: slot
                    drag.threshold: 2
                    drag.minimumX: 8; drag.maximumX: widgetLayer.width - slot.width - 8
                    drag.minimumY: 8; drag.maximumY: widgetLayer.height - slot.height - 8
                    onReleased: Widgets.lockSet(slot.w.type, {
                        x: Math.round((slot.x + slot.width / 2) / widgetLayer.width * 1000) / 1000,
                        y: Math.round((slot.y + slot.height / 2) / widgetLayer.height * 1000) / 1000 })
                }
                Rectangle {
                    visible: root.editing && !mover.drag.active
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: slot.y + slot.height + 52 > widgetLayer.height ? -height - 12 : parent.height + 12
                    width: bar.implicitWidth + 12; height: 40; radius: 20
                    color: Theme.surfaceContainerHighest
                    Row {
                        id: bar
                        anchors.centerIn: parent
                        spacing: 2
                        IconButton { size: 32; icon: "remove"; enabled_: slot.sc > 0.55; onClicked: Widgets.lockSet(slot.w.type, { size: Math.round((slot.sc - 0.1) * 10) / 10 }) }
                        StyledText { anchors.verticalCenter: parent.verticalCenter; text: Math.round(slot.sc * 100) + "%"; font.pixelSize: 11; width: 34; horizontalAlignment: Text.AlignHCenter }
                        IconButton { size: 32; icon: "add"; enabled_: slot.sc < 1.95; onClicked: Widgets.lockSet(slot.w.type, { size: Math.round((slot.sc + 0.1) * 10) / 10 }) }
                        IconButton { size: 32; icon: "style"; visible: (Widgets.kind(slot.w.type)?.styles ?? []).length > 1; onClicked: Widgets.lockStyleNext(slot.w.type) }
                        IconButton { size: 32; icon: "delete"; onClicked: Widgets.lockRemove(slot.w.type) }
                    }
                }
            }
        }
    }

    // Password pill
    Item {
        id: auth
        width: 360
        height: 56
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.78 + (1 - root.intro) * 80
        opacity: Math.min(1, root.intro)
        property real shake: 0

        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: auth; property: "shake"; to: -18; duration: Theme.dur(50) }
            NumberAnimation { target: auth; property: "shake"; to: 16; duration: Theme.dur(70) }
            NumberAnimation { target: auth; property: "shake"; to: -10; duration: Theme.dur(70) }
            NumberAnimation { target: auth; property: "shake"; to: 6; duration: Theme.dur(70) }
            NumberAnimation { target: auth; property: "shake"; to: 0; duration: Theme.dur(220); easing.type: Easing.OutBack }
        }
        Connections {
            target: LockState
            function onFailed() { shakeAnim.restart(); field.text = ""; field.forceActiveFocus() }
        }

        Rectangle {
            x: auth.shake
            width: parent.width
            height: parent.height
            radius: height / 2
            color: Theme.surfaceContainerHigh
            border.width: LockState.message !== "" ? 2 : 0
            border.color: Theme.errorColor

            Rectangle {
                id: av
                anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                width: 40; height: 40; radius: 20
                color: Theme.primaryContainer
                StyledText {
                    anchors.centerIn: parent
                    text: root.user.charAt(0).toUpperCase()
                    font.pixelSize: 18; font.weight: Font.Bold
                    color: Theme.colOnPrimaryContainer
                }
            }
            TextInput {
                id: field
                objectName: "lockField"
                anchors { left: av.right; leftMargin: 14; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                echoMode: TextInput.Password
                passwordCharacter: "●"
                enabled: !LockState.busy
                // the characters are drawn as shapes below; the text itself stays hidden
                color: "transparent"
                selectionColor: "transparent"
                selectedTextColor: "transparent"
                cursorVisible: false
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.letterSpacing: 2
                clip: true
                focus: true
                onAccepted: LockState.tryUnlock(text)
                Keys.onEscapePressed: text = ""
                onTextChanged: if (text !== "") LockState.message = ""

                // one M3 shape per character, popping in; the newest at the right edge
                Item {
                    anchors.fill: parent
                    clip: true
                    Row {
                        id: dots
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.min(0, parent.width - width)
                        spacing: 5
                        Behavior on x { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }
                        Repeater {
                            model: field.text.length
                            M3Shape {
                                id: dot
                                required property int index
                                width: 18; height: 18
                                shape: root.dotShapes[index % root.dotShapes.length]
                                color: LockState.busy ? Theme.outline : index % 3 === 1 ? Theme.tertiary : Theme.primary
                                scale: 0
                                rotation: -60
                                Component.onCompleted: { scale = 1; rotation = 0 }
                                Behavior on scale { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
                                Behavior on rotation { NumberAnimation { duration: Theme.dur(500); easing.type: Easing.OutBack } }
                            }
                        }
                    }
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !field.text
                    text: LockState.busy ? "Checking…" : "Password"
                    color: Theme.colOnSurfaceVariant
                    font.pixelSize: 15
                    font.weight: Font.Normal
                }
            }
            IconButton {
                id: go
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                style: "filled"
                icon: LockState.busy ? "" : "arrow_forward"
                onClicked: LockState.tryUnlock(field.text)
                LoadingIndicator {
                    anchors.centerIn: parent
                    width: 30; height: 30
                    visible: LockState.busy
                    running: visible
                    interval: 450
                    color: Theme.colOnPrimary
                }
            }
        }
    }
    StyledText {
        anchors { horizontalCenter: parent.horizontalCenter; top: auth.bottom; topMargin: 12 }
        text: LockState.message !== "" ? LockState.message : "Locked · " + root.user
        color: LockState.message !== "" ? Theme.errorColor : Theme.colOnSurfaceVariant
        font.weight: Font.Normal
        opacity: Math.min(1, root.intro)
    }

    Row {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 24
        spacing: 8
        opacity: Math.min(1, root.intro)
        IconButton { style: "tonal"; icon: "bedtime"; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
        IconButton {
            id: offBtn
            property bool sure: false
            style: sure ? "filled" : "tonal"
            icon: "power_settings_new"
            onClicked: { if (sure) Quickshell.execDetached(["systemctl", "poweroff"]); else { sure = true; sureTimer.restart() } }
            Timer { id: sureTimer; interval: 3000; onTriggered: offBtn.sure = false }
        }
        StyledText { anchors.verticalCenter: parent.verticalCenter; visible: offBtn.sure; text: "Tap again to power off"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
    }

    // Any click focuses the field
    MouseArea { anchors.fill: parent; z: -1; onClicked: field.forceActiveFocus() }
}
