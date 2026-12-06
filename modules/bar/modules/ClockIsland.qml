import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"

// Date, weather and time. Click for the calendar and forecast.
Island {
    id: root
    padding: 4
    spacing: 6
    interactive: true
    onClicked: m => { if (m.button === Qt.RightButton) Ui.toggle("cc"); else panel.open = !panel.open }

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

    // ── calendar + weather panel (CalendarPopup.qml) ──
    CalendarPopup { id: panel; anchorItem: root }
}
