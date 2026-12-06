import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"

// Searchable list of installed font families; each shown in its own face.
Column {
    id: root
    spacing: 8
    property var families: []
    readonly property var shown: families.filter(f => f.toLowerCase().includes(search.text.toLowerCase()))

    Process {
        running: true
        command: ["sh", "-c", "fc-list --format '%{family[0]}\\n' : | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: root.families = text.split("\n").map(s => s.trim())
                .filter(s => s && !/^(Material|Noto Color Emoji|Symbols Nerd)/.test(s))
        }
    }

    TextBox { id: search; width: parent.width; placeholderText: "Search fonts" }

    Rectangle {
        width: parent.width
        height: 220
        radius: Theme.r(16)
        color: Theme.surfaceContainer
        ListView {
            id: list
            anchors { fill: parent; margins: 6 }
            clip: true
            model: root.shown
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property string modelData
                readonly property bool cur: modelData === Config.o.fontFamily
                width: ListView.view.width
                height: 40
                radius: Theme.r(12)
                color: cur ? Theme.secondaryContainer : ma.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                Text {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    text: modelData
                    font.family: modelData
                    font.pixelSize: 15
                    color: cur ? Theme.colOnSecondaryContainer : Theme.colOnSurface
                }
                MaterialIcon {
                    visible: cur
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "check"; color: Theme.colOnSecondaryContainer
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Config.set("fontFamily", modelData) }
            }
        }
    }
}
