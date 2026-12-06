import QtQuick
import "../../config"
import "../../components"
import "../../services"

// A Claude Code permission request, inside the notch (modules/island/Notch.qml):
// Bit, what Claude wants to do, and Allow · Always · Deny · Deny & stop ·
// In terminal. The bar under it is the time left before the terminal asks.
Column {
    id: root
    required property var ask
    property color ink: Theme.colOnSurface
    property color inkSoft: Theme.colOnSurfaceVariant
    property color panel: Theme.surfaceContainerHighest
    property int more: 0                       // how many more are waiting behind this one
    spacing: 12

    property real now: Date.now()
    Timer { interval: 1000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = Date.now() }

    Row {
        width: parent.width
        spacing: 14
        ClaudePet { id: pet; mood: "asking"; px: 4.2; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - pet.width - 14
            spacing: 2
            Row {
                spacing: 6
                MaterialIcon { text: ClaudeWatch.icon(root.ask.tool); size: 18; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                StyledText { text: "Claude wants to " + ClaudeWatch.verb(root.ask.tool); color: root.ink; font.pixelSize: 15; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            }
            StyledText {
                text: root.ask.project + "  ·  " + ClaudeWatch.since(root.ask.time, root.now) + " ago" + (root.more ? "  ·  " + root.more + " more waiting" : "")
                font.pixelSize: 12; color: root.inkSoft
            }
        }
    }
    // the command / file / link
    Rectangle {
        readonly property string text: ClaudeWatch.detail(root.ask)
        visible: text !== ""
        width: parent.width
        height: Math.min(detailText.implicitHeight, 120) + 18
        radius: 14
        color: root.panel
        clip: true
        StyledText {
            id: detailText
            x: 12; y: 9; width: parent.width - 24
            text: parent.text
            color: root.ink
            font.family: "monospace"; font.pixelSize: 12
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 7; elide: Text.ElideRight
        }
    }
    Flow {
        width: parent.width
        spacing: 6
        Chip { size: 34; icon: "check"; text: "Allow"; filled: true; onClicked: ClaudeWatch.answer(root.ask.rid, "allow") }
        Chip {
            size: 34; icon: "done_all"
            visible: root.ask.suggestions > 0
            text: root.ask.rules.length ? "Always: " + root.ask.rules[0].slice(0, 30) + (root.ask.rules[0].length > 30 ? "…" : "") : "Always allow"
            onClicked: ClaudeWatch.answer(root.ask.rid, "always")
        }
        Chip { size: 34; icon: "close"; text: "Deny"; onClicked: ClaudeWatch.answer(root.ask.rid, "deny") }
        Chip { size: 34; icon: "front_hand"; text: "Deny & stop"; onClicked: ClaudeWatch.answer(root.ask.rid, "stop") }
        Chip { size: 34; icon: "terminal"; text: "In terminal"; onClicked: ClaudeWatch.answer(root.ask.rid, "terminal") }
    }
    // time left before the terminal asks instead
    Rectangle {
        width: parent.width; height: 4; radius: 2
        color: root.panel
        Rectangle {
            height: parent.height; radius: 2
            width: parent.width * Math.max(0, 1 - (root.now - root.ask.time) / 1000 / Math.max(10, Config.o.claudeAskWait))
            color: Theme.primary
            Behavior on width { NumberAnimation { duration: 1000 } }
        }
    }
}
