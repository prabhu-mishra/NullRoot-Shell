import QtQuick
import QtQuick.Effects
import Quickshell
import "../../config"
import "../../components"
import "../../services"

// digital: time + date on a card · stacked: hours over minutes, bare on the
// wallpaper · analog: hands on a cookie-shaped dial.
Item {
    id: root
    property string style: "digital"
    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight

    SystemClock { id: clock; precision: Config.o.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property string hh: Qt.formatTime(clock.date, Config.o.clock24h ? "hh" : "h")
    readonly property string mm: Qt.formatTime(clock.date, "mm")

    Loader {
        id: loader
        sourceComponent: root.style === "stacked" ? stacked : root.style === "analog" ? analog : root.style === "shape" ? shaped : root.style === "world" ? world : digital
    }

    Component {
        id: digital
        Card {
            padding: 22
            Column {
                spacing: 2
                StyledText {
                    text: root.hh + ":" + root.mm + (Config.o.clockSeconds ? ":" + Qt.formatTime(clock.date, "ss") : "")
                        + (Config.o.clock24h ? "" : " " + Qt.formatTime(clock.date, "AP"))
                    font.pixelSize: 64
                    font.weight: Font.Bold
                    color: Theme.primary
                }
                StyledText {
                    text: Fmt.long(clock.date)
                    font.pixelSize: 16
                    color: Theme.colOnSurfaceVariant
                }
            }
        }
    }

    Component {
        id: stacked
        Item {
            implicitWidth: col.implicitWidth
            implicitHeight: col.implicitHeight
            Column {
                id: col
                spacing: -34
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Theme.withAlpha("black", 0.45)
                    shadowBlur: 0.6
                    shadowVerticalOffset: 3
                }
                StyledText { text: root.hh; font.pixelSize: 128; font.weight: Font.Black; color: Theme.primary }
                StyledText { text: root.mm; font.pixelSize: 128; font.weight: Font.Black; color: Theme.tertiary }
                StyledText {
                    topPadding: 34
                    text: Fmt.long(clock.date)
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: Theme.colOnSurface
                }
            }
        }
    }

    Component {
        id: analog
        Item {
            implicitWidth: 200
            implicitHeight: 200
            readonly property real h: clock.date.getHours() % 12 + clock.date.getMinutes() / 60
            readonly property real m: clock.date.getMinutes() + clock.date.getSeconds() / 60

            ExpressiveShape {
                anchors.fill: parent
                lobes: 12
                depth: 0.045
                color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity)
            }
            Repeater {
                model: 12
                Rectangle {
                    required property int index
                    width: index % 3 === 0 ? 8 : 5; height: width; radius: width / 2
                    color: index % 3 === 0 ? Theme.primary : Theme.outline
                    x: 100 + 74 * Math.sin(index * Math.PI / 6) - width / 2
                    y: 100 - 74 * Math.cos(index * Math.PI / 6) - height / 2
                }
            }
            // hour hand
            Rectangle {
                width: 10; height: 52; radius: 5
                color: Theme.primary
                x: 95; y: 100 - height + 5
                transform: Rotation { origin.x: 5; origin.y: 47; angle: parent.h * 30 }
            }
            // minute hand
            Rectangle {
                width: 6; height: 72; radius: 3
                color: Theme.tertiary
                x: 97; y: 100 - height + 3
                transform: Rotation { origin.x: 3; origin.y: 69; angle: parent.m * 6 }
            }
            Rectangle { width: 14; height: 14; radius: 7; anchors.centerIn: parent; color: Theme.colOnSurface }
        }
    }

    // shape: the time inside a big expressive shape that changes every minute
    Component {
        id: shaped
        Item {
            implicitWidth: 230; implicitHeight: 230
            readonly property var shapes: ["cookie9", "clover4", "sunny", "flower", "softburst", "cookie12", "gem", "pentagon"]
            M3Shape {
                anchors.fill: parent
                shape: parent.shapes[clock.date.getMinutes() % parent.shapes.length]
                color: Theme.primaryContainer
                RotationAnimation on rotation { from: 0; to: 360; duration: 90000; loops: Animation.Infinite }
            }
            Column {
                anchors.centerIn: parent
                spacing: -18
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: root.hh; font.pixelSize: 78; font.weight: Font.Black; color: Theme.colOnPrimaryContainer }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: root.mm; font.pixelSize: 78; font.weight: Font.Black; color: Theme.primary }
            }
        }
    }

    // world: here and the cities from Settings → Language & region
    Component {
        id: world
        Card {
            padding: 18
            Column {
                spacing: 10
                Row {
                    spacing: 10
                    StyledText { text: Fmt.time(clock.date); font.pixelSize: 34; font.weight: Font.Black; color: Theme.primary }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        StyledText { text: "Here"; font.pixelSize: 12; font.weight: Font.Bold }
                        StyledText { text: Fmt.short(clock.date); font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                    }
                }
                Repeater {
                    model: WorldClock.zones.slice(0, 4)
                    Row {
                        required property string modelData
                        spacing: 10
                        Rectangle {
                            width: 34; height: 34; radius: 17
                            anchors.verticalCenter: parent.verticalCenter
                            readonly property int h: WorldClock.at(modelData)?.getUTCHours() ?? 12
                            color: h >= 7 && h < 19 ? Theme.primaryContainer : Theme.surfaceContainerHighest
                            MaterialIcon { anchors.centerIn: parent; size: 18; text: parent.h >= 7 && parent.h < 19 ? "light_mode" : "dark_mode"
                                color: parent.h >= 7 && parent.h < 19 ? Theme.colOnPrimaryContainer : Theme.colOnSurfaceVariant }
                        }
                        Column {
                            width: 130
                            StyledText { text: WorldClock.city(modelData); font.pixelSize: 13; font.weight: Font.DemiBold }
                            StyledText { text: WorldClock.diff(modelData); font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                        }
                        StyledText { anchors.verticalCenter: parent.verticalCenter; text: WorldClock.label(modelData); font.pixelSize: 18; font.weight: Font.Bold }
                    }
                }
                Chip {
                    visible: WorldClock.zones.length === 0
                    size: 30; icon: "add"; text: "Add cities"
                    onClicked: Ui.openSettings("region")
                }
            }
        }
    }
}
