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
        find: "This computer | memory ram processor cpu graphics gpu uptime version"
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

    // ── Share my hardware: a report the person sees first, then posts themselves ──
    property string report: ""
    property bool copied: false
    property bool saved: false
    onReportChanged: { copied = false; saved = false }
    function message() { return "NullRoot hardware report\n\n" + report }
    readonly property string repoUrl: "https://github.com/prabhu-mishra/NullRoot-Shell"
    function issueUrl() {
        const cpu = (report.match(/^Processor: (.*?) \(/m)?.[1] ?? "").replace(/\(R\)|\(TM\)|CPU|Processor|with .*$/gi, "").replace(/\s+/g, " ").trim()
        const mem = report.match(/^Memory: ([\d.]+ GB)/m)?.[1] ?? ""
        const body = "**How does NullRoot feel on this computer?** (smooth / a bit slow / slow, and what's slow?)\n\n\n"
                   + "```\n" + report + "\n```\n<sub>Made by Settings → About → Share my hardware</sub>\n"
        return repoUrl + "/issues/new?labels=hardware&title=" + encodeURIComponent("Hardware: " + cpu + (mem ? ", " + mem : ""))
             + "&body=" + encodeURIComponent(body)
    }
    Process {
        id: hw
        command: ["bash", Quickshell.shellDir + "/scripts/hwreport.sh", Config.o.barStyle ?? ""]
        stdout: StdioCollector { onStreamFinished: page.report = text.trim() }
    }

    SettingGroup {
        title: "Help make NullRoot faster"
        SettingRow {
            icon: "monitoring"
            title: "Share my hardware"
            sub: "A short report about this computer (processor, memory, graphics, screen) and how much NullRoot uses, so it can be made faster on computers like yours. You see it first: nothing is sent unless you press Send."
            Chip { icon: hw.running ? "hourglass_top" : "description"; text: hw.running ? "Measuring…" : page.report ? "Again" : "Make report"; filled: !page.report; onClicked: if (!hw.running) hw.running = true }
        }
        Rectangle {
            visible: page.report !== ""
            width: parent.width
            height: repCol.implicitHeight + 32
            radius: Theme.r(20)
            color: Theme.surfaceContainerHigh
            Column {
                id: repCol
                x: 16; y: 16; width: parent.width - 32
                spacing: 12
                TextEdit {
                    width: parent.width
                    text: page.report
                    readOnly: true; selectByMouse: true
                    wrapMode: Text.Wrap
                    font.family: "monospace"; font.pixelSize: 12
                    color: Theme.colOnSurface
                    selectionColor: Theme.primary; selectedTextColor: Theme.colOnPrimary
                }
                StyledText {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: 12
                    color: Theme.colOnSurfaceVariant
                    text: "That's all of it: no names, serial numbers, network addresses, files or apps. Send it to whoever looks after your NullRoot: WhatsApp and Telegram let you pick the chat, Save puts it in Downloads, and GitHub opens an issue you post from your own account (GitHub issues are public)."
                }
                Flow {
                    width: parent.width
                    spacing: 8
                    // no account needed: the chat app asks who to send it to
                    Chip { icon: "chat"; text: "WhatsApp"; filled: true; onClicked: Qt.openUrlExternally("https://wa.me/?text=" + encodeURIComponent(page.message())) }
                    Chip { icon: "send"; text: "Telegram"; onClicked: Qt.openUrlExternally("https://t.me/share/url?url=" + encodeURIComponent(page.repoUrl) + "&text=" + encodeURIComponent(page.message())) }
                    Chip { icon: "content_copy"; text: page.copied ? "Copied" : "Copy"; onClicked: { Quickshell.execDetached(["wl-copy", page.message()]); page.copied = true } }
                    Chip {
                        icon: page.saved ? "check" : "download"; text: page.saved ? "In Downloads" : "Save"
                        onClicked: {
                            Quickshell.execDetached(["sh", "-c", 'd="$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Downloads")"; mkdir -p "$d" && printf "%s\\n" "$1" > "$d/NullRoot hardware report.txt"', "sh", page.message()])
                            page.saved = true
                        }
                    }
                    Chip { icon: "code"; text: "GitHub"; onClicked: Qt.openUrlExternally(page.issueUrl()) }
                }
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
