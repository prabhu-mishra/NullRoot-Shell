import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Keyboard & mouse"
    sub: "Typing, pointer and touchpad. Changes work right away."

    SettingGroup {
        title: "Keyboard"
        SettingRow {
            icon: "keyboard"
            title: "Keyboard languages"
            find: "Keyboard languages | layouts hindi qwerty"
            sub: "Short codes with a comma: us,in is English and Hindi. Press Enter to apply."
            changed: HyprOpts.isOverridden("input:kb_layout")
            TextBox {
                width: 180
                text: HyprOpts.value("input:kb_layout", "us")
                onAccepted: HyprOpts.set("input:kb_layout", text.replace(/\s/g, ""))
            }
        }
        SettingRow {
            icon: "tune"
            title: "Switch languages with"
            find: "Switch languages with | layout options xkb caps escape"
            sub: "For Alt + Shift, type grp:alt_shift_toggle. More XKB options work too, like caps:escape."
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
            title: "Pointing at a window selects it"
            find: "Pointing at a window selects it | focus follows mouse"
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
    }

    SettingGroup {
        title: "Dictation"
        Component.onCompleted: Dictation.check()
        SettingRow {
            icon: "mic"
            find: "Type with your voice | dictation speech microphone"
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
