import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Terminal"
    sub: "How the terminal looks. New terminal windows show the changes."

    Component.onCompleted: Terminal.refresh()

    // ── setup status ──
    SettingGroup {
        SettingRow {
            icon: Terminal.ready ? "check_circle" : "download"
            find: "Terminal tools | install zsh starship"
            title: Terminal.ready ? "Everything is installed" : "Some tools are missing"
            sub: Terminal.ready
                 ? "Login shell: " + (Terminal.loginShell.split("/").pop() || "?")
                   + (Terminal.loginShell.endsWith("zsh") ? "" : " (setup can switch you to zsh)")
                 : "Setup installs them with pacman and asks for your password once."
            wide: true
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: Terminal.tools
                    Chip {
                        required property string modelData
                        size: 32
                        text: modelData
                        icon: Terminal.installed[modelData] ? "check" : "close"
                        selected: !!Terminal.installed[modelData]
                    }
                }
                Chip { size: 32; text: "Nerd Font"; icon: Terminal.nerdFont ? "check" : "close"; selected: Terminal.nerdFont }
            }
        }
    }
    Row {
        spacing: 8
        Chip { icon: "install_desktop"; text: Terminal.ready ? "Run setup again" : "Set up"; filled: !Terminal.ready; onClicked: Terminal.runSetup() }
        Chip { icon: "refresh"; text: "Check again"; onClicked: Terminal.refresh() }
        Chip { icon: "terminal"; text: "Open a terminal"; onClicked: Terminal.openTerminal() }
    }

    // ── prompt ──
    SettingGroup {
        ChoiceRow {
            key: "termPrompt"
            icon: "chevron_right"
            title: "Prompt style"
            sub: {
                switch (Config.o.termPrompt) {
                case "pills": return "Rounded Material pills: system, folder, git, language, time."
                case "minimal": return "Just ❯ on the left; folder, git and time on the right."
                }
                return "Your own ~/.config/starship.toml, untouched by NullRoot."
            }
            options: [
                { label: "Pills", value: "pills", icon: "view_week" },
                { label: "Minimal", value: "minimal", icon: "remove" },
                { label: "My own", value: "own", icon: "edit" }
            ]
        }
        SwitchRow {
            key: "termTransient"
            icon: "compress"
            title: "Tidy scrollback (zsh)"
            sub: "After you press Enter, the old prompt shrinks to ❯ so only the current line has the pills."
        }
        SwitchRow {
            key: "termGreeting"
            icon: "waving_hand"
            title: "Greeting"
            sub: "NullRoot logo and system info when a terminal opens."
        }
    }

    // ── what you get ──
    SettingGroup {
        SettingRow {
            icon: "keyboard"
            title: "Shortcuts"
            wide: true
            sub: "zsh: type gs, gp, gc, ga, gd, gl, gsw… then space to expand to the git command (bash: aliases).\n"
               + "Ctrl+R history search · Ctrl+T find files · z <folder> to jump · ↑ searches what you typed.\n"
               + "ll / la / lt list with icons and git status · x <archive> extracts · mkcd <dir>."
        }
        SettingRow {
            icon: "folder_open"
            title: "Edit the files yourself"
            sub: Quickshell.shellDir.replace(Quickshell.env("HOME"), "~") + "/terminal: starship.toml, starship-minimal.toml, zshrc, bashrc, kitty.conf"
            clickable: true
            onClicked: Quickshell.execDetached(["xdg-open", Terminal.repo])
        }
    }
}
