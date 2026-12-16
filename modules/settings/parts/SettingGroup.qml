import QtQuick
import "../../../config"
import "../../../components"

// A titled card of setting rows. `hint` says in one line what it's for;
// `advanced` ones start closed, so a page shows first what most people need.
Column {
    id: root
    property string title: ""
    property string hint: ""
    property string find: ""             // more words for the search: "name | words"
    property bool advanced: false
    property bool open: !advanced
    default property alias rows: box.data
    function flash() { glow.restart() }
    width: parent?.width ?? 600
    spacing: 8

    Item {
        visible: root.title !== "" && !root.advanced
        width: parent.width
        height: heading.height
        Column {
            id: heading
            x: 8; width: parent.width - 16
            spacing: 2
            StyledText { text: root.title; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.primary }
            StyledText { visible: root.hint !== ""; width: parent.width; wrapMode: Text.Wrap; text: root.hint; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
        }
    }
    Rectangle {
        width: parent.width
        height: (root.advanced ? head.height : 0) + body.height
        radius: Theme.r(24)
        color: Theme.surfaceContainerLow

        // closed groups: the whole line opens it
        Rectangle {
            id: head
            visible: root.advanced
            width: parent.width; height: Math.max(60, headText.height + 22)
            radius: parent.radius
            color: headMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"
            Column {
                id: headText
                anchors { left: parent.left; leftMargin: 22; right: chevron.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                StyledText { text: root.title; font.pixelSize: 15; font.weight: Font.DemiBold; color: Theme.primary }
                StyledText { visible: root.hint !== ""; width: parent.width; elide: Text.ElideRight; text: root.hint; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
            }
            MaterialIcon {
                id: chevron
                anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                text: "expand_more"
                rotation: root.open ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
                color: Theme.colOnSurfaceVariant
            }
            MouseArea { id: headMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open = !root.open }
        }
        Item {
            id: body
            y: root.advanced ? head.height : 0
            width: parent.width
            height: root.open ? box.implicitHeight + 8 : 0
            enabled: root.open
            clip: root.advanced
            Behavior on height { enabled: root.advanced; NumberAnimation { duration: Theme.dur(220); easing.type: Easing.OutCubic } }
            Column {
                id: box
                x: 4; y: 4
                width: parent.width - 8
                spacing: 2
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border { width: 2; color: Theme.primary }
            opacity: 0
            SequentialAnimation on opacity {
                id: glow
                running: false
                NumberAnimation { to: 1; duration: Theme.dur(200) }
                PauseAnimation { duration: 1400 }
                NumberAnimation { to: 0; duration: Theme.dur(700) }
            }
        }
    }
}
