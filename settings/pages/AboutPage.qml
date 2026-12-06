import QtQuick
import Quickshell
import Quickshell.Io
import "../../config"
import "../../components"
import "../../services"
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
            'echo "nr=$(cat "' + decodeURIComponent(Qt.resolvedUrl("../../VERSION").toString().replace(/^file:\/\//, "")) + '" 2>/dev/null)"'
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
        Item {
            id: logo
            x: 28; anchors.verticalCenter: parent.verticalCenter
            width: 92; height: 92
            LoadingIndicator { anchors.fill: parent; interval: 1100 }
            StyledText { anchors.centerIn: parent; text: "N"; font.pixelSize: 44; font.weight: Font.Black; color: Theme.colOnPrimary }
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
        Repeater {
            model: [
                { k: "SUPER + A", v: "Launcher" }, { k: "SUPER + C", v: "Control centre" },
                { k: "SUPER + W", v: "Terminal" }, { k: "SUPER + Q", v: "Close window" },
                { k: "SUPER + I", v: "NullRoot Settings" }, { k: "SUPER + SHIFT + W", v: "Wallpaper dock" },
                { k: "SUPER + M", v: "Momo" }, { k: "SUPER + SHIFT + N", v: "Notifications" },
                { k: "SUPER + L", v: "Lock" }, { k: "SUPER + Esc", v: "Session screen" },
                { k: "SUPER + K", v: "All shortcuts" }, { k: "SUPER + SHIFT + I", v: "Install apps" },
                { k: "SUPER + SHIFT + L", v: "Workspace layout" }, { k: "SUPER + ALT + M", v: "Minimize" },
                { k: "SUPER + CTRL + X", v: "Agents" }, { k: "SUPER + `", v: "Drop-down console" },
                { k: "SUPER + ALT + D (hold)", v: "Dictation" }, { k: "SUPER + CTRL + , / .", v: "Other screen" },
                { k: "Right-click desktop", v: "Edit widgets" }
            ]
            SettingRow {
                required property var modelData
                title: modelData.v
                Rectangle {
                    height: 30; width: keyText.implicitWidth + 20; radius: 8
                    color: Theme.surfaceContainerHighest
                    StyledText { id: keyText; anchors.centerIn: parent; text: modelData.k; font.family: "monospace"; font.pixelSize: 12 }
                }
            }
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.Wrap
        text: "MIT licensed. Built on Quickshell, matugen and Material Symbols."
        color: Theme.colOnSurfaceVariant
    }
}
