import QtQuick
import Quickshell

// Background part: no UI, runs while the plugin is on. Other parts of the
// same plugin can reach it as plugin.daemon (e.g. plugin.daemon.ticks).
Scope {
    id: root
    property var plugin                       // given by NullRoot
    property int ticks: 0

    Timer {
        interval: 60 * 1000
        running: true
        repeat: true
        onTriggered: root.ticks++
    }
}
