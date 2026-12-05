import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../../config"
import "../../components"
import "../../services"

// Now playing: spinning album art, "Artist - Title", play/pause.
Island {
    id: root
    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
                                  ?? Mpris.players.values[0] ?? null
    readonly property bool hasPlayer: player !== null
    padding: 5
    interactive: true
    onClicked: Ui.toggle("cc")
    onWheel: w => { if (w.angleDelta.y > 0) player?.next(); else player?.previous() }

    ClippingRectangle {
        id: art
        anchors.verticalCenter: parent.verticalCenter
        width: 22; height: 22
        radius: 11
        color: Theme.tertiaryContainer
        MaterialIcon { anchors.centerIn: parent; text: "music_note"; size: 14; color: Theme.colOnTertiaryContainer }
        Image {
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
        RotationAnimation on rotation {
            running: root.player?.isPlaying ?? false
            loops: Animation.Infinite
            from: art.rotation; to: art.rotation + 360
            duration: Theme.dur(8000)
        }
    }
    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 200)
        elide: Text.ElideRight
        font.pixelSize: 12
        text: {
            const a = root.player?.trackArtist ?? "", t = root.player?.trackTitle ?? ""
            return a && t ? a + " - " + t : t || a || (root.player?.identity ?? "")
        }
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 22; height: 22
        radius: playMouse.pressed ? 7 : 11
        color: Theme.primary
        Behavior on radius { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutBack } }
        MaterialIcon {
            anchors.centerIn: parent
            text: root.player?.isPlaying ? "pause" : "play_arrow"
            fill: 1; size: 16
            color: Theme.colOnPrimary
        }
        MouseArea {
            id: playMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.player?.togglePlaying()
        }
    }
}
