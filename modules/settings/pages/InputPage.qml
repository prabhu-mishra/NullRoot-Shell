import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Keyboard & mouse"
    sub: "Applied live to Hyprland, kept across restarts."

    SettingGroup {
        title: "Keyboard"
        SettingRow {
            icon: "keyboard"
            title: "Layouts"
            sub: "Comma-separated, e.g. us,in or us,de. Press Enter to apply."
            changed: HyprOpts.isOverridden("input:kb_layout")
            TextBox {
                width: 180
                text: HyprOpts.value("input:kb_layout", "us")
                onAccepted: HyprOpts.set("input:kb_layout", text.replace(/\s/g, ""))
            }
        }
        SettingRow {
            icon: "tune"
            title: "Layout options"
            sub: "XKB options, e.g. grp:alt_shift_toggle to switch layouts, caps:escape"
            changed: HyprOpts.isOverridden("input:kb_options")
            TextBox {
                width: 220
                text: HyprOpts.value("input:kb_options", "")
                onAccepted: HyprOpts.set("input:kb_options", text.replace(/\s/g, ""))
            }
        }
    }

    SettingGroup {
        title: "Mouse"
        HyprSlider {
            option: "input:sensitivity"
            icon: "mouse"
            title: "Pointer speed"
            sub: "0 is unchanged"
            stepSize: 0.05
        }
        ChoiceRow {
            icon: "ads_click"
            title: "Focus follows the mouse"
            current: Math.round(Number(HyprOpts.value("input:follow_mouse", 1)))
            changed: HyprOpts.isOverridden("input:follow_mouse")
            options: [
                { label: "Off", value: 0 },
                { label: "Always", value: 1 },
                { label: "Loose", value: 2 },
                { label: "Click only", value: 3 }
            ]
            onChosen: v => HyprOpts.set("input:follow_mouse", v)
        }
    }

    SettingGroup {
        title: "Touchpad"
        HyprSwitch { option: "input:touchpad:natural_scroll"; icon: "swipe_vertical"; title: "Natural scrolling"; sub: "Content moves with your fingers" }
        HyprSwitch { option: "input:touchpad:tap_to_click"; icon: "touch_app"; title: "Tap to click" }
        HyprSwitch { option: "input:touchpad:disable_while_typing"; icon: "keyboard_hide"; title: "Ignore the touchpad while typing" }
        SwitchRow {
            key: "gestures"; icon: "swipe"
            title: "Gestures"
            sub: "3 fingers: ← → workspaces, ↑ overview, ↓ control centre.  4 fingers: ← → take the window along, ↑ launcher, ↓ fullscreen."
        }
        SwitchRow {
            key: "floatBar"; icon: "web_asset"
            title: "Titlebar on floating windows"
            sub: "Minimize, maximize, tile and close above the window you're using."
        }
    }

    SettingGroup {
        title: "Dictation"
        Component.onCompleted: Dictation.check()
        SettingRow {
            icon: "mic"
            title: Dictation.info.ready ? "Hold Super + Alt + D and talk" : "Type with your voice"
            sub: Dictation.info.ready
                ? "Let go and the words are typed where you are. Works in Hindi and English, all on this computer."
                : "One-time setup: installs whisper.cpp and a speech model (about 150 MB). Nothing you say leaves this computer."
            Chip {
                visible: !Dictation.info.ready
                icon: "download"; text: "Set up"; filled: true
                onClicked: Dictation.setup()
            }
        }
    }
}
