import QtQuick
import qs.modules.controlcenter

// Control centre part: a round quick toggle under the built-in ones.
RoundToggle {
    id: root
    property var plugin                       // given by NullRoot
    readonly property bool on: plugin?.get("on", false) ?? false

    icon: plugin?.icon ?? "extension"
    label: plugin?.name ?? ""
    active: on
    onClicked: {
        plugin.set("on", !on)
        plugin.notify(plugin.name, !on ? "Switched on" : "Switched off")
    }
}
