import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// Your colours right now (from the wallpaper). Click one to copy its hex.
// shapes: six roles in expressive shapes · tones: each family light to dark.
Card {
    id: root
    property string style: "shapes"
    padding: 16
    property string copied: ""
    function hex(c) { return "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("") }
    function copy(c) { copied = hex(c); Quickshell.execDetached(["wl-copy", copied]); reset.restart() }
    Timer { id: reset; interval: 1500; onTriggered: root.copied = "" }
    readonly property var roles: [
        { n: "Primary", c: Theme.primary, s: "cookie9" }, { n: "Secondary", c: Theme.secondary, s: "clover4" },
        { n: "Tertiary", c: Theme.tertiary, s: "flower" }, { n: "Container", c: Theme.primaryContainer, s: "sunny" },
        { n: "Surface", c: Theme.surfaceContainerHighest, s: "pentagon" }, { n: "Error", c: Theme.errorColor, s: "gem" }
    ]
    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }

    Column {
        spacing: 10
        Grid {
            visible: root.style === "shapes"
            columns: 3; spacing: 12
            Repeater {
                model: root.roles
                Column {
                    required property var modelData
                    spacing: 4
                    M3Shape {
                        width: 70; height: 70; shape: modelData.s; color: modelData.c
                        scale: sm.containsMouse ? 1.08 : 1
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.copy(modelData.c) }
                    }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.n; font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                }
            }
        }
        Column {
            visible: root.style === "tones"
            spacing: 6
            Repeater {
                model: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.errorColor]
                Row {
                    required property color modelData
                    spacing: 3
                    Repeater {
                        model: 9
                        Rectangle {
                            required property int index
                            readonly property color c: index < 4 ? root.mix("white", modelData, 0.3 + index * 0.175) : root.mix(modelData, "black", (index - 4) * 0.18)
                            width: 28; height: 28
                            radius: index === 0 ? 14 : index === 8 ? 14 : 6
                            color: c
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.copy(parent.c) }
                        }
                    }
                }
            }
        }
        StyledText { text: root.copied ? "Copied " + root.copied : "Click a colour to copy it"; font.pixelSize: 11; color: root.copied ? Theme.primary : Theme.colOnSurfaceVariant }
    }
}
