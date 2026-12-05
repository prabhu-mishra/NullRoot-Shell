import QtQuick
import QtQuick.Effects
import Quickshell
import "../../config"
import "../../components"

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
        sourceComponent: root.style === "stacked" ? stacked : root.style === "analog" ? analog : digital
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
                    text: Qt.formatDate(clock.date, "dddd, d MMMM")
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
                    text: Qt.formatDate(clock.date, "dddd d MMMM")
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
}
