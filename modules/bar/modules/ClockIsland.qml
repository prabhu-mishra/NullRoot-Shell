import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../widgets/faces"
import "../../../config"
import "../../../components"
import "../../../services"

// Date, weather and time. Click for the calendar and forecast.
Island {
    id: root
    padding: 4
    spacing: 6
    interactive: true
    onClicked: m => { if (m.button === Qt.RightButton) Ui.toggle("cc"); else panel.visible = !panel.visible }

    SystemClock { id: clock; precision: Config.o.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }

    StyledText {
        visible: Config.o.clockDate && !Theme.barVertical
        leftPadding: 6
        text: Fmt.short(clock.date)
        font.pixelSize: 12
        color: Theme.colOnSurfaceVariant
    }
    Row {
        visible: Weather.ready && !Theme.barVertical
        spacing: 2
        MaterialIcon { anchors.verticalCenter: parent.verticalCenter; text: Weather.icon(Weather.now?.code, Weather.now?.isDay); size: 16; fill: 1; color: Theme.colOnSurfaceVariant }
        StyledText { anchors.verticalCenter: parent.verticalCenter; text: Weather.now ? Math.round(Weather.now.temp) + Weather.unit : ""; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
    }
    Rectangle {
        height: Theme.barVertical ? time.implicitHeight + 10 : 24
        width: Theme.barVertical ? 28 : time.implicitWidth + 20
        radius: Theme.barR(12)
        color: Theme.primaryContainer
        StyledText {
            id: time
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            lineHeight: 0.9
            text: Theme.barVertical
                ? Qt.formatTime(clock.date, Config.o.clock24h ? "hh\nmm" : "h\nmm") + (Config.o.clockSeconds ? "\n" + Qt.formatTime(clock.date, "ss") : "")
                : Qt.formatTime(clock.date, (Config.o.clock24h ? "hh:mm" : "h:mm")
                                + (Config.o.clockSeconds ? ":ss" : "") + (Config.o.clock24h ? "" : " AP"))
            font.pixelSize: 13
            font.weight: Font.Bold
            color: Theme.colOnPrimaryContainer
        }
    }

    // ── calendar + weather panel ──
    PopupWindow {
        id: panel
        visible: false
        color: "transparent"
        implicitWidth: 372
        implicitHeight: Math.min(760, body.implicitHeight + 28)
        anchor.item: root
        anchor.rect.x: Theme.barPosition === "left" ? root.width + 8 : Theme.barPosition === "right" ? -implicitWidth - 8 : root.width / 2 - implicitWidth / 2
        anchor.rect.y: Theme.barPosition === "top" ? root.height + 10 : Theme.barPosition === "bottom" ? -implicitHeight - 10 : 0
        onVisibleChanged: if (visible) Weather.refresh()
        HyprlandFocusGrab { windows: [panel]; active: panel.visible; onCleared: panel.visible = false }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusXL
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)

            Column {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 12

                // big time + date
                Column {
                    x: 4
                    StyledText {
                        text: Qt.formatTime(clock.date, Config.o.clock24h ? "hh:mm" : "h:mm AP")
                        font.pixelSize: 40; font.weight: Font.Bold
                    }
                    StyledText { text: Fmt.full(clock.date); font.pixelSize: 14; color: Theme.colOnSurfaceVariant }
                }

                // other cities (Settings → Language & region)
                Flow {
                    visible: WorldClock.zones.length > 0
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: WorldClock.zones
                        Rectangle {
                            required property string modelData
                            width: (parent.width - 8) / 2
                            height: 58
                            radius: Theme.r(18)
                            color: Theme.surfaceContainerHigh
                            Column {
                                x: 12; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                Row {
                                    spacing: 6
                                    StyledText { text: WorldClock.label(modelData); font.pixelSize: 17; font.weight: Font.Bold }
                                    StyledText { anchors.baseline: parent.children[0].baseline; text: WorldClock.city(modelData); font.pixelSize: 12; color: Theme.primary; width: 90; elide: Text.ElideRight }
                                }
                                StyledText { text: WorldClock.diff(modelData); font.pixelSize: 11; color: Theme.colOnSurfaceVariant; width: parent.width; elide: Text.ElideRight }
                            }
                        }
                    }
                }

                // weather
                Rectangle {
                    width: parent.width
                    height: wcol.implicitHeight + 24
                    radius: Theme.r(22)
                    color: Theme.surfaceContainerHigh
                    Column {
                        id: wcol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                        spacing: 10

                        // no place yet
                        Item {
                            visible: !Weather.hasPlace
                            width: parent.width; height: 44
                            StyledText { anchors.verticalCenter: parent.verticalCenter; text: "Add your place to see the weather"; font.pixelSize: 13; color: Theme.colOnSurfaceVariant }
                            Chip { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; size: 32; icon: "add_location"; text: "Set"; onClicked: { panel.visible = false; Ui.openSettings("display") } }
                        }
                        // now
                        Item {
                            visible: Weather.ready
                            width: parent.width; height: 64
                            MaterialIcon { id: wicon; anchors.verticalCenter: parent.verticalCenter; text: Weather.icon(Weather.now?.code, Weather.now?.isDay); size: 48; fill: 1; color: Theme.primary }
                            Column {
                                anchors { left: wicon.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                StyledText { text: Weather.now ? Math.round(Weather.now.temp) + Weather.unit : ""; font.pixelSize: 30; font.weight: Font.Bold }
                                StyledText { text: Weather.now ? Weather.words(Weather.now.code) + " · feels " + Math.round(Weather.now.feels) + Weather.unit : ""; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                            }
                            Column {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 2
                                StyledText { anchors.right: parent.right; text: Config.o.weatherPlace.split(",")[0]; font.pixelSize: 13; font.weight: Font.DemiBold }
                                StyledText { anchors.right: parent.right; text: Weather.now ? Weather.now.humidity + "% humidity  ·  " + Math.round(Weather.now.wind) + (Config.o.weatherUnit === "f" ? " mph" : " km/h") : ""; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                                StyledText {
                                    anchors.right: parent.right
                                    visible: Weather.sunrise > 0
                                    text: "↑ " + Qt.formatTime(new Date(Weather.sunrise), "h:mm") + "   ↓ " + Qt.formatTime(new Date(Weather.sunset), "h:mm AP")
                                    font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                                }
                            }
                        }
                        // next hours
                        Row {
                            visible: Weather.ready && Weather.hours.length > 0
                            width: parent.width
                            Repeater {
                                model: Weather.hours.filter((h, i) => i % 2 === 0).slice(0, 6)
                                Column {
                                    required property var modelData
                                    width: wcol.width / 6
                                    spacing: 2
                                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(new Date(modelData.time), Config.o.clock24h ? "HH" : "h AP"); font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                                    MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.icon(modelData.code, (h => h >= 6 && h < 18)(new Date(modelData.time).getHours())); size: 20; color: Theme.primary }
                                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.temp) + "°"; font.pixelSize: 12 }
                                }
                            }
                        }
                        // next days
                        Column {
                            visible: Weather.ready
                            width: parent.width
                            Repeater {
                                model: Weather.days.slice(1, 6)
                                Item {
                                    required property var modelData
                                    width: wcol.width; height: 26
                                    StyledText { anchors.verticalCenter: parent.verticalCenter; width: 70; text: Qt.formatDate(new Date(modelData.date + "T12:00"), "dddd").slice(0, 3); font.pixelSize: 12 }
                                    MaterialIcon { x: 64; anchors.verticalCenter: parent.verticalCenter; text: Weather.icon(modelData.code); size: 18; color: Theme.primary }
                                    StyledText { x: 92; anchors.verticalCenter: parent.verticalCenter; text: modelData.rain >= 20 ? modelData.rain + "%" : ""; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                                    StyledText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Math.round(modelData.min) + "°  /  " + Math.round(modelData.max) + "°"; font.pixelSize: 12 }
                                }
                            }
                        }
                        StyledText { visible: Weather.error !== "" && Weather.hasPlace; text: Weather.error; font.pixelSize: 12; color: Theme.errorColor }
                    }
                }

                CalendarFace { anchors.horizontalCenter: parent.horizontalCenter }

                // Momo's tasks for today
                Rectangle {
                    visible: Config.o.momoEnabled
                    width: parent.width
                    height: taskCol.implicitHeight + 20
                    radius: Theme.r(20)
                    color: Theme.surfaceContainerLow
                    Column {
                        id: taskCol
                        x: 14; y: 10
                        width: parent.width - 28
                        spacing: 6
                        Row {
                            width: parent.width
                            spacing: 8
                            MaterialIcon { text: "task_alt"; size: 18; color: Theme.primary }
                            StyledText { text: MomoTasks.todayList.length ? "Today · " + MomoTasks.todayList.length : "Nothing due today"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        }
                        Repeater {
                            model: MomoTasks.todayList.slice(0, 4)
                            Row {
                                required property var modelData
                                spacing: 8
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: "transparent"; border.width: 2
                                    border.color: modelData.priority === "high" ? Theme.errorColor : Theme.outline
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: MomoTasks.toggle(modelData.id) }
                                }
                                StyledText {
                                    width: taskCol.width - 24
                                    text: modelData.title + (modelData.due.length > 10 ? "  ·  " + modelData.due.slice(11) : "")
                                    elide: Text.ElideRight
                                    font.pixelSize: 12; font.weight: Font.Normal
                                    color: MomoTasks.isOverdue(modelData) ? Theme.errorColor : Theme.colOnSurface
                                }
                            }
                        }
                        StyledText {
                            text: "Open Momo's tasks ›"
                            font.pixelSize: 12; color: Theme.primary
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { panel.visible = false; Momo.openPanel("tasks") } }
                        }
                    }
                }
            }
        }
    }
}
