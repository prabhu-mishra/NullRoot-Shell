import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../../../config"
import "../../../components"

// card: art + titles + controls · disc: spinning round cover with titles.
Item {
    id: root
    property string style: "card"
    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
                                  ?? Mpris.players.values[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false
    implicitWidth: style === "disc" ? 220 : style === "pill" ? 400 : 320
    implicitHeight: style === "disc" ? 268 : style === "pill" ? 76 : 120

    Timer {
        interval: 1000; repeat: true
        running: root.playing
        onTriggered: root.player.positionChanged()
    }

    component Art: ClippingRectangle {
        color: Theme.tertiaryContainer
        MaterialIcon { anchors.centerIn: parent; text: "music_note"; size: parent.width * 0.4; color: Theme.colOnTertiaryContainer }
        Image {
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
    }
    component Controls: Row {
        spacing: 4
        IconButton { size: 34; icon: "skip_previous"; enabled_: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
        IconButton {
            size: 34; style: "filled"
            icon: root.playing ? "pause" : "play_arrow"
            enabled_: root.player !== null
            onClicked: root.player.togglePlaying()
        }
        IconButton { size: 34; icon: "skip_next"; enabled_: root.player?.canGoNext ?? false; onClicked: root.player.next() }
    }

    // ── card ──
    Card {
        visible: root.style === "card"
        width: parent.width; height: parent.height
        padding: 14
        Art { id: art; width: 92; height: 92; radius: Theme.r(20) }
        Column {
            x: 106; width: 320 - 28 - 106
            anchors.verticalCenter: art.verticalCenter
            spacing: 2
            StyledText {
                width: parent.width
                text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"
                font.pixelSize: 15; font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                text: root.player ? (root.player.trackArtist || root.player.identity || "") : "Play something to see it here"
                font.pixelSize: 12; font.weight: Font.Normal
                color: Theme.colOnSurfaceVariant
                elide: Text.ElideRight
            }
            Item { width: 1; height: 6 }
            Controls {}
        }
    }

    // ── disc ──
    Column {
        visible: root.style === "disc"
        width: parent.width
        spacing: 10
        Item {
            width: 200; height: 200
            anchors.horizontalCenter: parent.horizontalCenter
            Rectangle { anchors.fill: parent; radius: 100; color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity) }
            Art {
                id: disc
                anchors.centerIn: parent
                width: 184; height: 184; radius: 92
                RotationAnimation on rotation {
                    running: root.playing && root.style === "disc" && Theme.animate
                    from: disc.rotation; to: disc.rotation + 360
                    duration: 14000; loops: Animation.Infinite
                }
            }
            Rectangle { anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: Theme.surfaceContainer }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() }
        }
        Card {
            anchors.horizontalCenter: parent.horizontalCenter
            padding: 10
            width: parent.width
            height: 54
            Column {
                width: 200
                StyledText {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                    text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"
                    font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                    text: root.player?.trackArtist ?? ""
                    font.pixelSize: 12; font.weight: Font.Normal
                    color: Theme.colOnSurfaceVariant; elide: Text.ElideRight
                }
            }
        }
    }

    // ── pill: a long pill, round turning cover, wavy progress ──
    Rectangle {
        visible: root.style === "pill"
        anchors.fill: parent
        radius: height / 2
        color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity * 0.92)
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.45)
        Art {
            id: pillArt
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 56; height: 56; radius: 28
            RotationAnimation on rotation { running: root.playing && root.style === "pill" && Theme.animate; from: 0; to: 360; duration: 12000; loops: Animation.Infinite }
        }
        Column {
            x: 78; width: parent.width - 78 - 60
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            StyledText { width: parent.width; text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
            StyledText { width: parent.width; text: root.player ? (root.player.trackArtist || root.player.identity || "") : ""; font.pixelSize: 11; color: Theme.colOnSurfaceVariant; elide: Text.ElideRight }
            WavyProgress {
                width: parent.width; thickness: 3; amplitude: 2
                wavy: root.playing
                value: root.player && root.player.length > 0 ? root.player.position / root.player.length : 0
            }
        }
        IconButton {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            size: 44; style: "filled"
            icon: root.playing ? "pause" : "play_arrow"
            enabled_: root.player !== null
            onClicked: root.player.togglePlaying()
        }
    }
}
