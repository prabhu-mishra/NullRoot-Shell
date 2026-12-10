import QtQuick
import qs.modules.settings.parts

// Settings part: shown under the plugin in NullRoot Settings → Plugins.
SettingGroup {
    id: root
    property var plugin                       // given by NullRoot

    SwitchRow {
        icon: "notifications"
        title: "Example switch"
        sub: "Saved with plugin.set(\"example\", value)"
        checked: root.plugin?.get("example", true) ?? true
        onToggled: on => root.plugin.set("example", on)
    }
}
