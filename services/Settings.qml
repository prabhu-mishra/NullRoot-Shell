pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Bar style shortcut kept for the IPC handler; the value lives in Config.
Singleton {
    readonly property string barStyle: Config.o.barStyle
    readonly property bool islands: barStyle !== "strip"

    function setBarStyle(style) {
        if (style !== "islands" && style !== "strip") return
        Config.set("barStyle", style)
    }
}
