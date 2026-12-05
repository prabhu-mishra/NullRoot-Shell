import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../config"
import "../components"

// Now playing (any MPRIS player: browsers, Spotify, mpv...).
Rectangle {
    id: root
    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
                                  ?? Mpris.players.values[0] ?? null
    visible: player !== null
    implicitHeight: visible ? 104 : 0
    radius: Theme.r(24)
    color: Theme.surfaceContainerHigh

    // MPRIS doesn't push position updates; poll while playing.
    Timer {
        interval: 1000
        repeat: true
        running: root.visible && (root.player?.isPlaying ?? false)
        onTriggered: root.player.positionChanged()
    }

    ClippingRectangle {
        id: art
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: 80; height: 80
        radius: Theme.r(18)
        color: Theme.tertiaryContainer
        MaterialIcon { anchors.centerIn: parent; text: "music_note"; size: 32; color: Theme.colOnTertiaryContainer }
        Image {
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
    }

    Column {
        anchors { left: art.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 2
        StyledText {
            width: parent.width
            text: root.player?.trackTitle || "Unknown title"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        StyledText {
            width: parent.width
            text: root.player?.trackArtist || root.player?.identity || ""
            font.pixelSize: 12
            font.weight: Font.Normal
            color: Theme.colOnSurfaceVariant
            elide: Text.ElideRight
        }
        Item { width: 1; height: 4 }
        Row {
            spacing: 6
            IconButton { size: 34; icon: "skip_previous"; enabled_: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
            IconButton {
                size: 34; style: "filled"
                icon: root.player?.isPlaying ? "pause" : "play_arrow"
                onClicked: root.player.togglePlaying()
            }
            IconButton { size: 34; icon: "skip_next"; enabled_: root.player?.canGoNext ?? false; onClicked: root.player.next() }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 110; height: 4; radius: Theme.r(2)
                visible: (root.player?.length ?? 0) > 0
                color: Theme.surfaceContainerHighest
                Rectangle {
                    height: parent.height; radius: Theme.r(2)
                    color: Theme.primary
                    width: parent.width * Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))
                }
            }
        }
    }
}
