import QtQuick
import QtQuick.Controls
import "../../../config"
import "../../../components"
import "../../../services"

// Sticky note. Click and type; it saves on its own.
Rectangle {
    id: root
    required property var widget
    property string style: "yellow"
    implicitWidth: 230
    implicitHeight: 210
    radius: Theme.r(20)
    rotation: -1.5
    color: style === "primary" ? Theme.primaryContainer
         : style === "tertiary" ? Theme.tertiaryContainer : "#f8e38c"
    readonly property color ink: style === "primary" ? Theme.colOnPrimaryContainer
         : style === "tertiary" ? Theme.colOnTertiaryContainer : "#3b3000"

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: -8; width: 70; height: 18; radius: 4
        rotation: 2
        color: Theme.withAlpha("white", 0.35)
    }

    Flickable {
        id: flick
        anchors { fill: parent; margins: 16; topMargin: 18 }
        contentHeight: edit.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        TextArea.flickable: TextArea {
            id: edit
            Component.onCompleted: text = root.widget.text ?? ""
            placeholderText: "Write something…"
            placeholderTextColor: Theme.withAlpha(root.ink, 0.5)
            wrapMode: TextEdit.Wrap
            color: root.ink
            font.family: Theme.fontFamily
            font.pixelSize: 15
            background: null
            padding: 0
            selectByMouse: true
            enabled: !Ui.widgetEdit
            onTextChanged: if (activeFocus) saver.restart()
        }
    }
    Timer {
        id: saver
        interval: 600
        onTriggered: Widgets.update(root.widget.id, { text: edit.text })
    }
}
