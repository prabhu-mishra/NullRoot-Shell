import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../config"
import "../components"
import "../services"

// What you see while locked: blurred wallpaper, big two-tone clock,
// now playing, and the password field. Shakes on a wrong password.
Item {
    id: root
    anchors.fill: parent

    readonly property string user: Quickshell.env("USER") ?? "user"
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property var battery: UPower.displayDevice
    property real intro: 0
    Component.onCompleted: { introAnim.start(); field.forceActiveFocus() }
    NumberAnimation on intro { id: introAnim; running: false; to: 1; duration: Theme.dur(900); easing.type: Easing.OutBack; easing.overshoot: 1.2 }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Image {
        id: wall
        anchors.fill: parent
        source: "file://" + Wallpapers.current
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
    Row {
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
            text: Qt.formatTime(clock.date, "hh")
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
        text: Qt.formatDate(clock.date, "dddd, d MMMM")
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    // Now playing chip
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; top: dateText.bottom; topMargin: 18 }
        visible: root.player !== null
        height: 40
        width: Math.min(480, media.implicitWidth + 32)
        radius: Theme.r(20)
        color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.85)
        Row {
            id: media
            anchors.centerIn: parent
            spacing: 10
            MaterialIcon { text: "music_note"; fill: 1; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 400)
                elide: Text.ElideRight
                text: (root.player?.trackTitle ?? "") + (root.player?.trackArtist ? "  ·  " + root.player.trackArtist : "")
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
                anchors { left: av.right; leftMargin: 14; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                echoMode: TextInput.Password
                passwordCharacter: "●"
                enabled: !LockState.busy
                color: Theme.colOnSurface
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.letterSpacing: 2
                clip: true
                focus: true
                onAccepted: LockState.tryUnlock(text)
                Keys.onEscapePressed: text = ""
                onTextChanged: if (text !== "") LockState.message = ""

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
                icon: LockState.busy ? "hourglass_top" : "arrow_forward"
                onClicked: LockState.tryUnlock(field.text)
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

    // Any click focuses the field
    MouseArea { anchors.fill: parent; z: -1; onClicked: field.forceActiveFocus() }
}
