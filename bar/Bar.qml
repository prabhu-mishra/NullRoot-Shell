import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Mpris
import "../config"
import "../services"
import "modules"

// Top bar. Two looks (Settings.barStyle):
//   islands: transparent bar with floating pills
//   strip:   one solid full-width bar whose ends curve down into the screen corners
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    readonly property bool strip: !Settings.islands
    readonly property int r: Theme.screenCorner

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + r          // room for the strip's corner curves
    exclusiveZone: Theme.barHeight
    color: "transparent"
    mask: Region { item: barArea }               // corner area never blocks clicks

    Item {
        id: barArea
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Theme.barHeight

        // Strip background
        Rectangle {
            anchors.fill: parent
            color: Theme.surfaceContainer
            opacity: bar.strip ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
        }

        Row {
            anchors { left: parent.left; leftMargin: bar.strip ? 8 : 10; verticalCenter: parent.verticalCenter }
            spacing: 6
            Start { visible: Config.o.barStart }
            Workspaces { barScreen: bar.screen }
            Media { visible: Config.o.barMedia && hasPlayer }
            ActiveWindow { visible: Config.o.barActiveWindow && (!Config.o.barMedia || Mpris.players.values.length === 0) && title.length > 0 }
            Tray { barWindow: bar; visible: Config.o.barTray && hasItems }
        }

        ClockIsland { anchors.centerIn: parent }

        Row {
            anchors { right: parent.right; rightMargin: bar.strip ? 8 : 10; verticalCenter: parent.verticalCenter }
            spacing: 6
            // plugin bar parts
            Repeater {
                model: Plugins.withPart("bar")
                Loader {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    Component.onCompleted: setSource(Plugins.file(modelData, "bar"), { plugin: Plugins.api(modelData.id) })
                    onStatusChanged: if (status === Loader.Error) Plugins.markFailed(modelData.id, "bar")
                }
            }
            NotifIsland { visible: Config.o.barNotifs }
            StatusIsland {}
            PowerIsland { visible: Config.o.barPower }
        }
    }

    // Concave corners under the strip's ends
    Repeater {
        model: 2
        Shape {
            required property int index
            width: bar.r; height: bar.r
            y: Theme.barHeight
            x: index === 0 ? 0 : bar.width - bar.r
            opacity: bar.strip ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
            preferredRendererType: Shape.CurveRenderer
            transform: Scale { xScale: index === 0 ? 1 : -1; origin.x: bar.r / 2 }
            ShapePath {
                fillColor: Theme.surfaceContainer
                strokeWidth: -1
                startX: 0; startY: 0
                PathLine { x: bar.r; y: 0 }
                PathArc { x: 0; y: bar.r; radiusX: bar.r; radiusY: bar.r; direction: PathArc.Counterclockwise }
                PathLine { x: 0; y: 0 }
            }
        }
    }
}
