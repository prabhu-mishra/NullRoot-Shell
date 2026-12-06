import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Mpris
import "../../config"
import "../../components"
import "../../services"
import "modules"

// The bar, on any screen edge (Settings → Bar → Position). Two looks (Settings.barStyle):
//   islands: transparent bar with floating pills, each with an animated border
//   strip:   one solid bar whose ends curve into the screen corners
// On the left or right it becomes a column and the islands stack their parts.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    visible: !Theme.barless                       // notch / island types: modules/island/Notch.qml instead

    readonly property bool strip: !Settings.islands
    readonly property int r: Theme.screenCorner
    readonly property string pos: Theme.barPosition
    readonly property bool vertical: Theme.barVertical
    readonly property int thick: Theme.barHeight

    anchors { top: pos !== "bottom"; bottom: pos !== "top"; left: pos !== "right"; right: pos !== "left" }
    implicitHeight: vertical ? 0 : thick + r     // + room for the strip's corner curves
    implicitWidth: vertical ? thick + r : 0
    exclusiveZone: thick
    color: "transparent"
    mask: Region { item: barArea }               // corner area never blocks clicks

    Item {
        id: barArea
        x: bar.pos === "right" ? bar.width - bar.thick : 0
        y: bar.pos === "bottom" ? bar.height - bar.thick : 0
        width: bar.vertical ? bar.thick : bar.width
        height: bar.vertical ? bar.height : bar.thick

        // Strip background
        Rectangle {
            anchors.fill: parent
            color: Theme.surfaceContainer
            opacity: bar.strip ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
        }
        // Strip: animated line along the edge that faces your windows
        Item {
            visible: bar.strip && Config.o.barBorder
            x: bar.pos === "left" ? parent.width - 2 : 0
            y: bar.pos === "top" ? parent.height - 2 : 0
            width: bar.vertical ? 2 : parent.width
            height: bar.vertical ? parent.height : 2
            GlowBorder { thickness: 1; radius: 0 }
        }

        // start of the bar: left end, or the top of a side bar
        Grid {
            id: startGroup
            rows: bar.vertical ? Math.max(1, startGroup.shown) : 1
            columns: bar.vertical ? 1 : Math.max(1, startGroup.shown)
            // parts showing right now (a Grid leaves room for every row it's told about)
            readonly property int shown: [...children].filter(c => c.visible && !String(c).startsWith("QQuickRepeater")).length
            spacing: 6
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            x: bar.vertical ? (parent.width - width) / 2 : (bar.strip ? 8 : 10)
            y: bar.vertical ? (bar.strip ? 8 : 10) : (parent.height - height) / 2
            Start { visible: Config.o.barStart }
            Workspaces { barScreen: bar.screen }
            Media { visible: Config.o.barMedia && hasPlayer }
            ActiveWindow { visible: !bar.vertical && Config.o.barActiveWindow && (!Config.o.barMedia || Mpris.players.values.length === 0) && title.length > 0 }
            Tray { barWindow: bar; visible: Config.o.barTray && hasItems }
        }

        ClockIsland {
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2
        }

        // end of the bar: right end, or the bottom of a side bar
        Grid {
            id: endGroup
            rows: bar.vertical ? Math.max(1, endGroup.shown) : 1
            columns: bar.vertical ? 1 : Math.max(1, endGroup.shown)
            // parts showing right now (a Grid leaves room for every row it's told about)
            readonly property int shown: [...children].filter(c => c.visible && !String(c).startsWith("QQuickRepeater")).length
            spacing: 6
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            x: bar.vertical ? (parent.width - width) / 2 : parent.width - width - (bar.strip ? 8 : 10)
            y: bar.vertical ? parent.height - height - (bar.strip ? 8 : 10) : (parent.height - height) / 2
            // plugin bar parts
            Repeater {
                model: Plugins.withPart("bar")
                Loader {
                    required property var modelData
                    Component.onCompleted: setSource(Plugins.file(modelData, "bar"), { plugin: Plugins.api(modelData.id) })
                    onStatusChanged: if (status === Loader.Error) Plugins.markFailed(modelData.id, "bar")
                }
            }
            RecordIsland {}
            MomoTimerIsland {}
            UpdatesIsland {}
            PhoneIsland {}
            NotifIsland { visible: Config.o.barNotifs }
            StatusIsland {}
            PowerIsland { visible: Config.o.barPower }
        }
    }

    // Strip style: concave corners where the bar meets the screen corners.
    // One shape (filled top-left corner), mirrored for each place it's needed.
    Repeater {
        model: 2
        Shape {
            required property int index
            readonly property bool second: index === 1
            width: bar.r; height: bar.r
            x: bar.pos === "left" ? bar.thick
             : bar.pos === "right" ? bar.width - bar.thick - bar.r
             : (second ? bar.width - bar.r : 0)
            y: bar.pos === "top" ? bar.thick
             : bar.pos === "bottom" ? bar.height - bar.thick - bar.r
             : (second ? bar.height - bar.r : 0)
            readonly property bool flipX: bar.pos === "right" || (!bar.vertical && second)
            readonly property bool flipY: bar.pos === "bottom" || (bar.vertical && second)
            opacity: bar.strip ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(300) } }
            preferredRendererType: Shape.CurveRenderer
            transform: Scale { xScale: flipX ? -1 : 1; yScale: flipY ? -1 : 1; origin.x: bar.r / 2; origin.y: bar.r / 2 }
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
