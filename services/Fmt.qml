pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Dates and times the way you set them in Settings → Language & region:
// day-month or month-day order, 24 h or 12 h, week starting Monday or Sunday.
Singleton {
    readonly property bool mdy: Config.o.dateOrder === "mdy"
    readonly property int weekStart: Config.o.weekStart === 0 ? 0 : 1
    function time(d) { return Qt.formatTime(d, Config.o.clock24h ? "HH:mm" : "h:mm AP") }
    function short(d) { return Qt.formatDate(d, mdy ? "ddd MMM d" : "ddd d MMM") }          // Sat 6 Dec
    function long(d) { return Qt.formatDate(d, mdy ? "dddd, MMMM d" : "dddd, d MMMM") }     // Saturday, 6 December
    function full(d) { return Qt.formatDate(d, mdy ? "dddd, MMMM d, yyyy" : "dddd, d MMMM yyyy") }
    // calendar grids: day letters and where the 1st falls
    readonly property var dayLetters: weekStart === 0 ? ["S", "M", "T", "W", "T", "F", "S"] : ["M", "T", "W", "T", "F", "S", "S"]
    function offset(firstOfMonth) { return weekStart === 0 ? firstOfMonth.getDay() : (firstOfMonth.getDay() + 6) % 7 }
}
