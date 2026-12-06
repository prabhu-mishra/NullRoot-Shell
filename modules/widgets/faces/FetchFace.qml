import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Your system at a glance, fetch-style.
// card: labelled rows with colour dots · terminal: a monospace prompt.
Card {
    id: root
    property string style: "card"
    padding: 18
    readonly property var f: WidgetData.fetch
    readonly property var rows: [
        { k: "os", i: "deployed_code", v: f.os }, { k: "kernel", i: "memory", v: f.kernel }, { k: "wm", i: "dashboard", v: f.wm },
        { k: "shell", i: "terminal", v: f.shell }, { k: "uptime", i: "schedule", v: f.uptime }, { k: "pkgs", i: "inventory_2", v: f.packages },
        { k: "cpu", i: "developer_board", v: f.cpu }, { k: "gpu", i: "auto_awesome_mosaic", v: (f.gpu ?? []).join(" + ") }, { k: "memory", i: "memory_alt", v: f.memory }
    ].filter(r => r.v !== undefined && r.v !== "")
    readonly property var dots: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.errorColor, Theme.primaryContainer, Theme.tertiaryContainer]

    Column {
        visible: root.style === "card"
        spacing: 6
        Row {
            spacing: 12
            Item {
                width: 52; height: 52
                M3Shape { anchors.fill: parent; shape: "cookie6"; color: Theme.primary }
                MaterialIcon { anchors.centerIn: parent; text: "terminal"; fill: 1; size: 26; color: Theme.colOnPrimary }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                StyledText { text: (root.f.user ?? "") + "@" + (root.f.host ?? ""); font.pixelSize: 17; font.weight: Font.Bold; color: Theme.primary }
                StyledText { text: "NullRoot on " + (root.f.os ?? "Linux"); font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
            }
        }
        Repeater {
            model: root.rows
            Row {
                required property var modelData
                spacing: 10
                MaterialIcon { text: modelData.i; size: 16; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                StyledText { width: 62; text: modelData.k; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.colOnSurfaceVariant }
                StyledText { width: 220; text: String(modelData.v); elide: Text.ElideRight; font.pixelSize: 12 }
            }
        }
        Row {
            topPadding: 4; spacing: 6
            Repeater { model: root.dots; Rectangle { required property color modelData; width: 18; height: 18; radius: 9; color: modelData } }
        }
    }

    Column {
        visible: root.style === "terminal"
        spacing: 2
        Text { text: "<font color='" + Theme.primary + "'>" + (root.f.user ?? "") + "@" + (root.f.host ?? "") + "</font> <font color='" + Theme.colOnSurfaceVariant + "'>~</font> $ fetch"
               textFormat: Text.StyledText; font.family: "monospace"; font.pixelSize: 13; color: Theme.colOnSurface }
        Repeater {
            model: root.rows
            Text {
                required property var modelData
                width: 320; elide: Text.ElideRight
                text: "<font color='" + Theme.tertiary + "'>" + modelData.k.padEnd(7, " ").replace(/ /g, "&nbsp;") + "</font> " + modelData.v
                textFormat: Text.StyledText; font.family: "monospace"; font.pixelSize: 12; color: Theme.colOnSurface
            }
        }
        Row {
            topPadding: 4
            Repeater { model: root.dots; Rectangle { required property color modelData; width: 22; height: 12; color: modelData } }
        }
    }
}
