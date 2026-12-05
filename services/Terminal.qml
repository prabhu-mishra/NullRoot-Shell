pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Terminal settings → ~/.config/nullroot/terminal.sh, which terminal/common.sh
// reads in every new zsh / bash. Also knows which terminal tools are installed.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.config/nullroot"
    readonly property string repo: Quickshell.shellDir + "/terminal"
    readonly property var tools: ["zsh", "starship", "fzf", "eza", "bat", "zoxide", "fastfetch"]
    property var installed: ({})
    property bool nerdFont: false
    property string loginShell: ""
    readonly property bool ready: tools.every(t => installed[t]) && nerdFont

    readonly property string text: "# Written by NullRoot Settings → Terminal\n"
        + "NR_PROMPT=" + Config.o.termPrompt + "\n"
        + "NR_GREETING=" + (Config.o.termGreeting ? 1 : 0) + "\n"
        + "NR_TRANSIENT=" + (Config.o.termTransient ? 1 : 0) + "\n"
    onTextChanged: writeTimer.restart()
    Timer { id: writeTimer; interval: 300; onTriggered: out.setText(root.text) }
    FileView { id: out; path: root.dir + "/terminal.sh"; printErrors: false }

    function refresh() { check.running = true }
    Process {
        id: check
        command: ["sh", "-c",
            "for t in " + root.tools.join(" ") + "; do command -v $t >/dev/null && echo tool:$t; done;"
            + "fc-list | grep -qi 'Nerd Font' && echo font;"
            + "echo shell:$(getent passwd $(id -un) | cut -d: -f7)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const inst = {}
                let font = false, sh = ""
                for (const l of text.split("\n")) {
                    if (l.startsWith("tool:")) inst[l.slice(5)] = true
                    else if (l === "font") font = true
                    else if (l.startsWith("shell:")) sh = l.slice(6)
                }
                root.installed = inst
                root.nerdFont = font
                root.loginShell = sh
            }
        }
    }

    // Opens kitty with the installer (it asks for your password there)
    function runSetup() {
        Quickshell.execDetached(["kitty", "--title", "NullRoot terminal setup", "sh", "-c",
            "'" + repo + "/setup.sh'; echo; read -p 'Press Enter to close' _"])
    }
    function openTerminal() { Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "terminal"]) }

    Component.onCompleted: { writeTimer.restart(); refresh() }
}
