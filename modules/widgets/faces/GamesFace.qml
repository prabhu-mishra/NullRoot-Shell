import QtQuick
import QtQuick.Effects
import "../../../config"
import "../../../components"
import "../../../services"

// Your installed Steam games, read from your Steam folder.
// shelf: covers in a row · hero: the last one you played, big, with Play.
Card {
    id: root
    property string style: "shelf"
    padding: 16
    readonly property var games: WidgetData.steam.games ?? []
    readonly property var last: games[0] ?? null

    Column {
        spacing: 10
        Row {
            spacing: 8
            MaterialIcon { text: "sports_esports"; size: 18; color: Theme.primary }
            StyledText { text: "Games"; font.pixelSize: 14; font.weight: Font.Bold }
            StyledText { visible: root.games.length > 0; text: "· " + root.games.length; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
        }
        Column {
            visible: root.games.length === 0
            spacing: 6
            StyledText { text: WidgetData.steam.installed === false ? "Steam isn't installed" : "No games installed yet"; font.pixelSize: 13; color: Theme.colOnSurfaceVariant }
            Chip { visible: WidgetData.steam.installed === false; size: 30; icon: "download"; text: "Get Steam"; onClicked: { Ui.pkgQuery = "steam"; Ui.open("packages") } }
        }

        // shelf
        Flickable {
            visible: root.style === "shelf" && root.games.length > 0
            width: 380; height: 150
            contentWidth: shelf.implicitWidth
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: shelf
                spacing: 10
                Repeater {
                    model: root.games
                    Rectangle {
                        required property var modelData
                        width: 100; height: 150
                        radius: Theme.r(14)
                        color: Theme.surfaceContainerHighest
                        clip: true
                        scale: gm.containsMouse ? 1.04 : 1
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Image { anchors.fill: parent; source: modelData.art ? "file://" + modelData.art : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 200 }
                        StyledText { visible: !modelData.art; anchors.fill: parent; anchors.margins: 8; text: modelData.name; wrapMode: Text.Wrap; font.pixelSize: 12; verticalAlignment: Text.AlignBottom }
                        MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: WidgetData.play(modelData.id) }
                    }
                }
            }
        }

        // hero
        Rectangle {
            visible: root.style === "hero" && !!root.last
            width: 380; height: 170
            radius: Theme.r(18)
            color: Theme.surfaceContainerHighest
            clip: true
            Image {
                anchors.fill: parent
                source: root.last ? "file://" + (root.last.hero || root.last.art) : ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 760
            }
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.4; color: "transparent" } GradientStop { position: 1; color: Theme.withAlpha("black", 0.75) } } }
            Column {
                anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                spacing: 6
                StyledText { text: root.last?.name ?? ""; font.pixelSize: 20; font.weight: Font.Black; color: "white" }
                StyledText { visible: (root.last?.last ?? 0) > 0; text: "Last played " + Qt.formatDate(new Date((root.last?.last ?? 0) * 1000), "d MMM"); font.pixelSize: 11; color: "#ddd" }
            }
            Chip { anchors { right: parent.right; bottom: parent.bottom; margins: 12 } size: 36; icon: "play_arrow"; text: "Play"; filled: true; onClicked: WidgetData.play(root.last.id) }
        }
    }
}
