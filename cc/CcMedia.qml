import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../config"
import "../components"

// Compact now-playing: the cover fills the card under a scrim.
ClippingRectangle {
    id: root
    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
                                  ?? Mpris.players.values[0] ?? null
    radius: Theme.r(22)
    color: Theme.tertiaryContainer

    Timer {
        interval: 1000; repeat: true
        running: root.visible && (root.player?.isPlaying ?? false)
        onTriggered: root.player.positionChanged()
    }

    Image {
        id: cover
        anchors.fill: parent
        source: root.player?.trackArtUrl ?? ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
        layer.enabled: visible
        layer.effect: MultiEffect { blurEnabled: true; blur: 0.5; blurMax: 32; saturation: 0.15 }
    }
    MaterialIcon {
        visible: !cover.visible
        anchors { right: parent.right; top: parent.top; margins: 14 }
        text: "music_note"; size: 48
        color: Theme.withAlpha(Theme.colOnTertiaryContainer, 0.4)
    }
    Rectangle {
        anchors.fill: parent
        visible: cover.visible
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.15) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.7) }
        }
    }
    readonly property color fg: cover.visible ? "white" : Theme.colOnTertiaryContainer

    Column {
        anchors { left: parent.left; right: parent.right; bottom: controls.top; margins: 14; bottomMargin: 6 }
        StyledText {
            width: parent.width
            text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"
            font.pixelSize: 15; font.weight: Font.Bold
            elide: Text.ElideRight
            color: root.fg
        }
        StyledText {
            width: parent.width
            text: root.player ? (root.player.trackArtist || root.player.identity || "") : "Start some music"
            font.pixelSize: 12; font.weight: Font.Normal
            elide: Text.ElideRight
            color: root.fg; opacity: 0.85
        }
    }
    Row {
        id: controls
        anchors { left: parent.left; bottom: progress.top; leftMargin: 8; bottomMargin: 4 }
        spacing: 2
        IconButton { size: 36; icon: "skip_previous"; enabled_: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
        IconButton {
            size: 36; style: "filled"
            icon: root.player?.isPlaying ? "pause" : "play_arrow"
            enabled_: root.player !== null
            onClicked: root.player.togglePlaying()
        }
        IconButton { size: 36; icon: "skip_next"; enabled_: root.player?.canGoNext ?? false; onClicked: root.player.next() }
    }
    Rectangle {
        id: progress
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14; bottomMargin: 12 }
        height: 4; radius: 2
        visible: (root.player?.length ?? 0) > 0
        color: Theme.withAlpha(root.fg, 0.25)
        Rectangle {
            height: parent.height; radius: 2
            color: root.fg
            width: parent.width * Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))
        }
    }
}
