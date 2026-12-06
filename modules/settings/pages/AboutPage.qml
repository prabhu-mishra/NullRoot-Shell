import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    id: page
    title: "About"

    property var info: ({})
    Process {
        running: true
        command: ["sh", "-c", [
            '. /etc/os-release; echo "os=$PRETTY_NAME"',
            'echo "kernel=$(uname -r)"',
            'echo "host=$(cat /etc/hostname 2>/dev/null || uname -n)"',
            'echo "cpu=$(grep -m1 "model name" /proc/cpuinfo | cut -d: -f2- | sed "s/^ *//")"',
            'echo "cores=$(nproc)"',
            'echo "mem=$(awk \'/MemTotal/ {printf "%.1f GiB", $2/1048576}\' /proc/meminfo)"',
            'echo "gpu=$(lspci 2>/dev/null | grep -E "VGA|3D" | head -1 | sed "s/.*: //")"',
            'echo "hypr=$(hyprctl version 2>/dev/null | head -1 | cut -d" " -f2)"',
            'echo "qs=$(qs --version 2>/dev/null | head -1 | cut -d" " -f2)"',
            'echo "nr=$(cat "' + decodeURIComponent(Qt.resolvedUrl("../../../VERSION").toString().replace(/^file:\/\//, "")) + '" 2>/dev/null)"'
        ].join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) }
                page.info = o
            }
        }
    }

    // hero
    Rectangle {
        width: parent.width
        height: 150
        radius: Theme.r(28)
        color: Theme.primaryContainer
        NullLogo {
            id: logo
            x: 24; anchors.verticalCenter: parent.verticalCenter
            size: 112
            hovered: logoHover.hovered
            HoverHandler { id: logoHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: logo.play() }
        }
        Column {
            anchors { left: logo.right; leftMargin: 24; verticalCenter: parent.verticalCenter }
            spacing: 2
            StyledText { text: "NullRoot-Shell" + (page.info.nr ? "  v" + page.info.nr : ""); font.pixelSize: 28; font.weight: Font.Bold; color: Theme.colOnPrimaryContainer }
            StyledText { text: "Material 3 Expressive desktop for Hyprland"; font.pixelSize: 14; font.weight: Font.Normal; color: Theme.colOnPrimaryContainer }
            StyledText {
                text: (Quickshell.env("USER") ?? "") + "@" + (page.info.host ?? "")
                font.pixelSize: 13; color: Theme.colOnPrimaryContainer; opacity: 0.8
            }
        }
    }

    SettingGroup {
        title: "This computer"
        Repeater {
            model: [
                { icon: "computer",       t: "System",       v: page.info.os },
                { icon: "terminal",       t: "Kernel",       v: page.info.kernel },
                { icon: "memory",         t: "Processor",    v: page.info.cpu ? page.info.cpu + " (" + page.info.cores + " threads)" : "" },
                { icon: "memory_alt",     t: "Memory",       v: page.info.mem },
                { icon: "developer_board", t: "Graphics",    v: page.info.gpu },
                { icon: "desktop_windows", t: "Hyprland",    v: page.info.hypr },
                { icon: "code",           t: "Quickshell",   v: page.info.qs },
                { icon: "schedule",       t: "Uptime",       v: SysStats.uptime.replace(/^up /, "") }
            ]
            SettingRow {
                required property var modelData
                visible: !!modelData.v
                icon: modelData.icon
                title: modelData.t
                sub: modelData.v ?? ""
            }
        }
    }

    SettingGroup {
        title: "Shortcuts"
        SettingRow {
            icon: "keyboard"
            title: "Every shortcut, searchable"
            sub: "Read from your hyprland.lua, so it's always up to date. Super + K from anywhere."
            Chip { icon: "open_in_new"; text: "Show"; filled: true; onClicked: { Ui.settingsOpen = false; Ui.toggle("keybinds") } }
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.Wrap
        text: "MIT licensed. Built on Quickshell, matugen and Material Symbols."
        color: Theme.colOnSurfaceVariant
    }
}
