import QtQuick
import QtQuick.Effects
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// A picture or animated GIF stuck on the desktop.
// plain: as it is · round: in a circle · tilted: a little crooked with a shadow.
// Edit widgets to set the file (or drop a path); −/+ for size.
Item {
    id: root
    property string style: "plain"
    property var widget: ({})
    readonly property string file: (widget.text ?? "").replace(/^~/, Quickshell.env("HOME"))
    readonly property real ratio: img.implicitWidth > 0 ? img.implicitHeight / img.implicitWidth : 1
    implicitWidth: style === "round" ? 180 : 200
    implicitHeight: style === "round" ? 180 : Math.max(60, Math.min(400, 200 * ratio))

    AnimatedImage {
        id: img
        source: root.file ? "file://" + root.file : ""
        playing: visible || root.style === "round"
        asynchronous: true
        visible: false
        anchors.fill: parent
        fillMode: root.style === "round" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
    }
    // plain / tilted
    Item {
        visible: root.style !== "round" && !!root.file
        anchors.fill: parent
        rotation: root.style === "tilted" ? -6 : 0
        layer.enabled: root.style === "tilted"
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.withAlpha("black", 0.55); shadowBlur: 0.7; shadowVerticalOffset: 6; shadowHorizontalOffset: 3 }
        AnimatedImage { anchors.fill: parent; source: img.source; fillMode: Image.PreserveAspectFit; asynchronous: true; playing: parent.visible }
    }
    // round
    Rectangle { id: circleMask; visible: false; layer.enabled: true; anchors.fill: parent; radius: width / 2 }
    MultiEffect {
        visible: root.style === "round" && !!root.file
        anchors.fill: parent
        source: img
        maskEnabled: true
        maskSource: circleMask
    }
    Rectangle {
        visible: root.style === "round" && !!root.file
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 4
        border.color: Theme.primary
    }
    // nothing yet
    Rectangle {
        visible: !root.file || img.status === Image.Error
        anchors.fill: parent
        radius: Theme.radiusXL
        color: Theme.withAlpha(Theme.surfaceContainer, 0.8)
        border.width: 2
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.8)
        Column {
            anchors.centerIn: parent
            spacing: 4
            MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "add_reaction"; size: 36; color: Theme.colOnSurfaceVariant }
            StyledText { text: img.status === Image.Error ? "Can't open that file" : "Edit widgets to pick a picture"; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
        }
    }
    TextBox {
        visible: Ui.widgetEdit && !!root.widget.id      // not in gallery previews
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
        implicitHeight: 32
        text: root.widget.text ?? ""
        placeholderText: "Picture or GIF path"
        onAccepted: Widgets.update(root.widget.id, { text: text.trim() })
    }
    DropArea {
        anchors.fill: parent
        onDropped: d => { if (d.hasUrls) Widgets.update(root.widget.id, { text: decodeURIComponent(String(d.urls[0]).replace(/^file:\/\//, "")) }) }
    }
}
