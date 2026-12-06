import QtQuick
import QtQuick.Effects
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// digital: time + date on a card · stacked: hours over minutes, bare on the
// wallpaper · analog: hands on a cookie-shaped dial.
Item {
    id: root
    property string style: "digital"
    property var widget: ({})
    readonly property string marks: widget.marks ?? "dots"
    readonly property string dateStyle: widget.date ?? "none"
    readonly property bool secs: widget.seconds ?? false
    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight

    SystemClock { id: clock; precision: Config.o.clockSeconds || root.secs || root.style === "pixel" ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property string hh: Qt.formatTime(clock.date, Config.o.clock24h ? "hh" : "h")
    readonly property string mm: Qt.formatTime(clock.date, "mm")

    Loader {
        id: loader
        sourceComponent: root.style === "stacked" ? stacked : root.style === "analog" ? analog : root.style === "shape" ? shaped : root.style === "world" ? world : root.style === "pixel" ? pixel : root.style === "quote" ? quoted : digital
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

    Component { id: analog; Dial {} }

    // an analog dial: a scalloped face, marks of your choice, hands that
    // sweep, an optional seconds hand and date
    component Dial: Item {
        id: dial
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
        // dots
        Repeater {
            model: root.marks === "dots" ? 12 : 0
            Rectangle {
                required property int index
                width: index % 3 === 0 ? 8 : 5; height: width; radius: width / 2
                color: index % 3 === 0 ? Theme.primary : Theme.outline
                x: 100 + 74 * Math.sin(index * Math.PI / 6) - width / 2
                y: 100 - 74 * Math.cos(index * Math.PI / 6) - height / 2
            }
        }
        // lines: 60 ticks, longer on the hours
        Repeater {
            model: root.marks === "lines" ? 60 : 0
            Rectangle {
                required property int index
                readonly property bool hour: index % 5 === 0
                width: hour ? 3 : 1.5; height: hour ? 12 : 6; radius: 1
                color: hour ? Theme.primary : Theme.withAlpha(Theme.outline, 0.7)
                x: 100 - width / 2; y: 12
                transform: Rotation { origin.x: width / 2; origin.y: 88; angle: index * 6 }
            }
        }
        // numbers
        Repeater {
            model: root.marks === "numbers" ? 12 : 0
            StyledText {
                required property int index
                readonly property int n: index === 0 ? 12 : index
                text: n
                font.pixelSize: n % 3 === 0 ? 22 : 15
                font.weight: n % 3 === 0 ? Font.Black : Font.DemiBold
                color: n % 3 === 0 ? Theme.primary : Theme.colOnSurfaceVariant
                x: 100 + 72 * Math.sin(index * Math.PI / 6) - implicitWidth / 2
                y: 100 - 72 * Math.cos(index * Math.PI / 6) - implicitHeight / 2
            }
        }
        // date
        Rectangle {
            visible: root.dateStyle === "bubble"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 128
            width: 58; height: 26; radius: 13
            color: Theme.primaryContainer
            StyledText { anchors.centerIn: parent; text: Qt.formatDate(clock.date, "ddd d"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.colOnPrimaryContainer }
        }
        DateBadge { visible: root.dateStyle === "badge"; anchors.centerIn: parent; ring: 92 }
        // hour hand
        Rectangle {
            width: 10; height: 52; radius: 5
            color: Theme.primary
            x: 95; y: 100 - height + 5
            transform: Rotation { origin.x: 5; origin.y: 47; angle: dial.h * 30 }
        }
        // minute hand
        Rectangle {
            width: 6; height: 72; radius: 3
            color: Theme.tertiary
            x: 97; y: 100 - height + 3
            transform: Rotation { origin.x: 3; origin.y: 69; angle: dial.m * 6 }
        }
        // seconds hand
        Rectangle {
            visible: root.secs
            width: 2; height: 82; radius: 1
            color: Theme.errorColor
            x: 99; y: 100 - 72
            transform: Rotation { origin.x: 1; origin.y: 72; angle: clock.date.getSeconds() * 6
                Behavior on angle { enabled: clock.date.getSeconds() !== 0; NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 2.5 } } }
        }
        Rectangle { width: 14; height: 14; radius: 7; anchors.centerIn: parent; color: Theme.colOnSurface }
    }

    // the date written around a circle, turning slowly
    component DateBadge: Item {
        id: badge
        property real ring: 60
        width: ring * 2 + 20; height: width
        readonly property string words: (Qt.formatDate(clock.date, "dddd · d MMMM · ")).toUpperCase()
        RotationAnimation on rotation { from: 0; to: 360; duration: 40000; loops: Animation.Infinite; running: badge.visible }
        Repeater {
            model: badge.words.length
            Text {
                required property int index
                readonly property real a: index / badge.words.length * 2 * Math.PI
                text: badge.words[index]
                font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold
                color: Theme.primary
                x: badge.width / 2 + badge.ring * Math.sin(a) - width / 2
                y: badge.height / 2 - badge.ring * Math.cos(a) - height / 2
                rotation: a * 180 / Math.PI
            }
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
            DateBadge { visible: root.dateStyle === "badge"; anchors.centerIn: parent; ring: 128 }
            Rectangle {
                visible: root.dateStyle === "bubble"
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -6 }
                width: 86; height: 28; radius: 14
                color: Theme.primary
                StyledText { anchors.centerIn: parent; text: Qt.formatDate(clock.date, "ddd d MMM"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.colOnPrimary }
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

    // pixel: dot-matrix digits that light up as they change
    readonly property var glyphs: ({
        "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
        "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        ":": ["0", "0", "1", "0", "1", "0", "0"]
    })
    Component {
        id: pixel
        Card {
            padding: 20
            Column {
                spacing: 12
                Row {
                    spacing: 8
                    Repeater {
                        model: (root.hh.padStart(2, "0") + ":" + root.mm).split("")
                        Grid {
                            id: glyph
                            required property string modelData
                            readonly property var rows: root.glyphs[modelData] ?? root.glyphs["0"]
                            columns: rows[0].length
                            spacing: 2
                            Repeater {
                                model: glyph.rows.length * glyph.columns
                                Rectangle {
                                    required property int index
                                    readonly property bool lit: glyph.rows[Math.floor(index / glyph.columns)][index % glyph.columns] === "1"
                                    width: 8; height: 8; radius: 2
                                    color: lit ? (glyph.modelData === ":" ? (clock.date.getSeconds() % 2 ? Theme.tertiary : Theme.withAlpha(Theme.tertiary, 0.25)) : Theme.primary)
                                               : Theme.withAlpha(Theme.colOnSurface, 0.06)
                                    Behavior on color { ColorAnimation { duration: 300 } }
                                }
                            }
                        }
                    }
                }
                Row {
                    spacing: 8
                    StyledText { text: Fmt.long(clock.date); font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.colOnSurfaceVariant; font.family: "monospace" }
                    StyledText { visible: !Config.o.clock24h; text: Qt.formatTime(clock.date, "AP"); font.pixelSize: 14; font.weight: Font.Bold; color: Theme.primary; font.family: "monospace" }
                }
            }
        }
    }

    // quote: the dial with a short saying under it, a new one every hour
    readonly property var sayings: [
        "Small steps still move you forward.", "Done is better than perfect.", "Rest is part of the work.",
        "Make it work, then make it nice.", "One thing at a time.", "Drink some water.",
        "You've solved harder problems than this.", "Slow is smooth, smooth is fast.", "Ship it, then improve it.",
        "Breathe. Then begin.", "Curiosity beats talent.", "Today counts.",
        "Thoda thoda karke sab ho jaata hai.", "Kal ka kaam aaj, aaj ka abhi… ya thodi der baad.", "Pehle chai, phir code."
    ]
    Component {
        id: quoted
        Card {
            padding: 18
            Column {
                spacing: 12
                Dial { anchors.horizontalCenter: parent.horizontalCenter }
                StyledText {
                    width: 220
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "“" + root.sayings[(clock.date.getDate() * 24 + clock.date.getHours()) % root.sayings.length] + "”"
                    font.pixelSize: 14; font.italic: true
                    color: Theme.colOnSurfaceVariant
                }
            }
        }
    }
}
