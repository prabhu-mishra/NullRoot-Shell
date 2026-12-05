import QtQuick
import "../config"

// Drives `value` 0 -> 1 with an M3-Expressive spring when opened (overshoots
// a little, then settles) and a quick ease-in when closed. Bind panel
// scale/offset/opacity to `value`, and window visibility to `shown`.
Item {
    id: root
    property bool open: false
    property real overshoot: Theme.springOvershoot
    property real value: 0
    readonly property bool shown: open || value > 0.001

    onOpenChanged: {
        anim.stop()
        anim.to = open ? 1 : 0
        anim.duration = open ? Theme.springIn : Theme.springOut
        anim.easing.type = open ? Easing.OutBack : Easing.InCubic
        anim.easing.overshoot = overshoot
        anim.start()
    }

    NumberAnimation { id: anim; target: root; property: "value" }
}
