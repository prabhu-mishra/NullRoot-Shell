import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// A photo frame for a folder of pictures (~/Pictures by default; in edit mode
// type another folder). Changes every 10 minutes or on click.
// card: fills the card with a date chip · polaroid: white border and a caption · shape: inside a cookie.
Item {
    id: root
    property string style: "card"
    property var widget: ({})
    readonly property string folder: (widget.text && widget.text.startsWith("/")) ? widget.text : Quickshell.env("HOME") + "/Pictures"
    implicitWidth: style === "polaroid" ? 236 : style === "shape" ? 220 : 300
    implicitHeight: style === "polaroid" ? 280 : style === "shape" ? 220 : 210
    property int pick: 0

    FolderListModel {
        id: pics
        folder: "file://" + root.folder
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG"]
        showDirs: false
        onCountChanged: root.shuffle()
    }
    function shuffle() { if (pics.count) pick = Math.floor(Math.random() * pics.count) }
    Timer { interval: 600000; repeat: true; running: true; onTriggered: root.shuffle() }
    readonly property string file: pics.count ? pics.get(pick % pics.count, "filePath") ?? "" : ""
    readonly property var when: pics.count ? pics.get(pick % pics.count, "fileModified") : null

    Image {
        id: img
        source: root.file ? "file://" + root.file : ""
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 600
        visible: false
        width: root.style === "polaroid" ? 212 : root.width
        height: root.style === "polaroid" ? 212 : root.height
    }

    // card
    Rectangle {
        visible: root.style === "card"
        anchors.fill: parent
        radius: Theme.radiusXL
        color: Theme.surfaceContainer
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: cardMask }
        Image { anchors.fill: parent; source: img.source; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 600 }
    }
    Rectangle { id: cardMask; visible: false; layer.enabled: true; width: root.width; height: root.height; radius: Theme.radiusXL }
    Rectangle {
        visible: root.style === "card" && !!root.when
        anchors { left: parent.left; bottom: parent.bottom; margins: 12 }
        height: 26; width: dt.implicitWidth + 20; radius: 13
        color: Theme.withAlpha(Theme.surface, 0.75)
        StyledText { id: dt; anchors.centerIn: parent; text: root.when ? Qt.formatDate(root.when, "d MMM yyyy") : ""; font.pixelSize: 11; font.weight: Font.DemiBold }
    }

    // polaroid
    Rectangle {
        visible: root.style === "polaroid"
        anchors.fill: parent
        color: "#f7f4ee"
        radius: 6
        rotation: -2
        Image { x: 12; y: 12; width: 212; height: 212; source: img.source; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 500 }
        Text {
            x: 12; y: 232; width: 212
            text: root.file ? root.file.split("/").pop().replace(/\.[^.]+$/, "").replace(/[_-]+/g, " ").slice(0, 28) : ""
            horizontalAlignment: Text.AlignHCenter
            font.family: "Comic Sans MS, Caveat, cursive"
            font.pixelSize: 16; color: "#3a352e"
            elide: Text.ElideRight
        }
    }

    // shape
    M3Shape { id: shapeMask; visible: false; layer.enabled: true; width: root.width; height: root.height; shape: "cookie9"; color: "white" }
    MultiEffect {
        visible: root.style === "shape"
        anchors.fill: parent
        source: img
        maskEnabled: true
        maskSource: shapeMask
    }

    Column {
        visible: pics.count === 0
        anchors.centerIn: parent
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "photo_library"; size: 36; color: Theme.colOnSurfaceVariant }
        StyledText { text: "No pictures in " + root.folder.replace(Quickshell.env("HOME"), "~"); font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
    }
    MouseArea { anchors.fill: parent; enabled: !Ui.widgetEdit; cursorShape: Qt.PointingHandCursor; onClicked: root.shuffle(); onDoubleClicked: Qt.openUrlExternally("file://" + root.file) }

    // edit mode: choose the folder
    TextBox {
        visible: Ui.widgetEdit && !!root.widget.id      // not in gallery previews
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
        implicitHeight: 34
        text: root.widget.text ?? ""
        placeholderText: "Folder (default ~/Pictures)"
        onAccepted: Widgets.update(root.widget.id, { text: text.trim().replace(/^~/, Quickshell.env("HOME")) })
    }
}
