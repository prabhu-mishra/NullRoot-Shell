pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Bar style shortcut kept for the IPC handler; the value lives in Config.
Singleton {
    readonly property string barStyle: Config.o.barStyle
    readonly property bool islands: barStyle !== "strip"     // the notch and island types reuse the island look for their parts

    function setBarStyle(style) {
        if (!["islands", "strip", "notch", "island"].includes(style)) return
        Config.set("barStyle", style)
    }
}
