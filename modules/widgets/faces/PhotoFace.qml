import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// A photo frame for a folder of pictures (your wallpapers by default; in edit
// mode type another folder). It changes by itself (every 10 minutes unless
// you pick another time in its options) or on click. In edit mode, ◀ ▶ find
// a picture and the pin keeps that one; pin again to go back to random.
// card: fills the card with a date chip · polaroid: white border and a caption · shape: inside a cookie.
Item {
    id: root
    property string style: "card"
    property var widget: ({})
    readonly property string folder: (widget.text && widget.text.startsWith("/")) ? widget.text : Wallpapers.directory
    readonly property string pinned: widget.pin ?? ""           // a picture kept in place; "" = random
    readonly property int every: widget.every ?? 10              // minutes; 0 = only on click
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
    // another one at random, never the same twice in a row
    function shuffle() {
        if (pinned || !pics.count) return
        if (pics.count === 1) { pick = 0; return }
        let n = pick
        while (n === pick) n = Math.floor(Math.random() * pics.count)
        pick = n
    }
    function step(d) { if (pics.count) pick = (pick + d + pics.count) % pics.count }
    function togglePin() { Widgets.update(widget.id, { pin: pinned ? "" : current }) }
    Timer { interval: Math.max(1, root.every) * 60000; repeat: true; running: !root.pinned && root.every > 0; onTriggered: root.shuffle() }
    readonly property string current: pics.count ? pics.get(pick % pics.count, "filePath") ?? "" : ""
    readonly property string file: pinned || current
    readonly property var when: pinned ? null : pics.count ? pics.get(pick % pics.count, "fileModified") : null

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
        visible: pics.count === 0 && !root.pinned
        anchors.centerIn: parent
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "photo_library"; size: 36; color: Theme.colOnSurfaceVariant }
        StyledText { text: "No pictures in " + root.folder.replace(Quickshell.env("HOME"), "~"); font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
    }
    MouseArea { anchors.fill: parent; enabled: !Ui.widgetEdit; cursorShape: Qt.PointingHandCursor; onClicked: root.shuffle(); onDoubleClicked: Qt.openUrlExternally("file://" + root.file) }

    // kept in place: a small pin
    Rectangle {
        visible: !!root.pinned && !Ui.widgetEdit && root.style !== "shape"
        anchors { right: parent.right; top: parent.top; margins: 10 }
        width: 26; height: 26; radius: 13
        color: Theme.withAlpha(Theme.surface, 0.75)
        MaterialIcon { anchors.centerIn: parent; text: "keep"; size: 15; fill: 1; color: Theme.primary }
    }

    // edit mode: find a picture, keep it, or choose the folder
    Column {
        visible: Ui.widgetEdit && !!root.widget.id      // not in gallery previews
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
        spacing: 6
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: pickRow.implicitWidth + 12; height: 44; radius: 22
            color: Theme.withAlpha(Theme.surfaceContainerHighest, 0.92)
            Row {
                id: pickRow
                anchors.centerIn: parent
                spacing: 4
                IconButton { size: 36; icon: "chevron_left"; enabled_: !root.pinned; onClicked: root.step(-1) }
                IconButton { size: 36; icon: "keep"; style: root.pinned ? "filled" : "tonal"; onClicked: root.togglePin() }
                IconButton { size: 36; icon: "chevron_right"; enabled_: !root.pinned; onClicked: root.step(1) }
            }
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.pinned ? "Kept: " + root.pinned.split("/").pop() : "Random · pin to keep this one"
            font.pixelSize: 11; font.weight: Font.DemiBold
            width: Math.min(implicitWidth, parent.width); elide: Text.ElideMiddle
            style: Text.Outline; styleColor: Theme.withAlpha(Theme.surface, 0.8)
        }
        TextBox {
            width: parent.width
            implicitHeight: 34
            text: root.widget.text ?? ""
            placeholderText: "Folder (default ~/Pictures/Wallpapers)"
            onAccepted: Widgets.update(root.widget.id, { text: text.trim().replace(/^~/, Quickshell.env("HOME")) })
        }
    }
}
