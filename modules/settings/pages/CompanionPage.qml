import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Momo"
    sub: "Your desktop companion. Call Momo with Super + M or a click."

    SettingGroup {
        title: "Momo"
        SwitchRow { key: "momoEnabled"; icon: "pets"; title: "Show Momo"; sub: "Hides on its own in fullscreen and on the lock screen." }
        ChoiceRow {
            key: "momoCorner"; icon: "picture_in_picture_alt"; title: "Corner"
            options: [{ label: "Bottom left", value: "bl" }, { label: "Bottom right", value: "br" }]
        }
        SliderRow { key: "momoSize"; icon: "aspect_ratio"; title: "Size"; from: 0.6; to: 1.6; stepSize: 0.05; format: v => Math.round(v * 100) + "%" }
        SwitchRow { key: "momoSounds"; icon: "volume_up"; title: "Sounds" }
        SliderRow { key: "momoVolume"; icon: "graphic_eq"; title: "Sound volume"; from: 0; to: 1; stepSize: 0.05 }
    }

    SettingGroup {
        title: "When she speaks up"
        SwitchRow { key: "momoRemind"; icon: "notifications_active"; title: "Task reminders"; sub: "5 minutes before, and when it's time." }
        SwitchRow { key: "momoBreaks"; icon: "self_improvement"; title: "Break nudges"; sub: "After a long stretch at the screen. Not in games or focus sessions." }
        SliderRow { key: "momoBreakMin"; icon: "timelapse"; title: "Nudge after"; from: 30; to: 180; stepSize: 15; format: v => Math.round(v) + " min" }
        SwitchRow { key: "momoBattery"; icon: "battery_alert"; title: "Low battery"; sub: "At 15% and 5%, when not charging." }
        SwitchRow { key: "momoHeat"; icon: "device_thermostat"; title: "PC running hot"; sub: "At 90 °C or more, at most every 30 minutes." }
        SwitchRow { key: "momoPhone"; icon: "smartphone"; title: "Phone battery low"; sub: "Your phone or tablet (KDE Connect) at 15%." }
        SwitchRow { key: "momoUpdates"; icon: "system_update"; title: "Updates"; sub: "Once a day, when updates are waiting." }
        SwitchRow { key: "momoChatter"; icon: "chat_bubble"; title: "Small talk"; sub: "A line now and then, for company." }
    }

    SettingGroup {
        title: "AI (optional)"
        hint: "For free chat. Momo does everything above without it"
        advanced: true
        SettingRow {
            icon: "info"
            title: "Without AI, Momo still does everything above"
            sub: "Reminders, timers, volume, themes, apps, weather… An AI only adds free chat and odd phrasings. Your words go to the provider you pick."
        }
        ChoiceRow {
            key: "momoAi"; icon: "psychology"; title: "Provider"
            options: [{ label: "Off", value: "off" }, { label: "OpenAI-compatible", value: "openai" }, { label: "Anthropic", value: "anthropic" }]
        }
        SettingRow {
            visible: Config.o.momoAi !== "off"
            icon: "key"
            find: "API key | ai openai anthropic"
            title: MomoAi.hasKey ? "Key saved ✓" : "API key"
            sub: "Kept in ~/.config/nullroot/momo-keys.json (only you can read it). Press Enter to save; empty + Enter removes it."
            TextBox {
                id: keyBox
                width: 220
                echoMode: TextInput.Password
                placeholderText: MomoAi.hasKey ? "••••••••  (saved)" : "paste key"
                onAccepted: { MomoAi.setKey(text); text = "" }
            }
        }
        SettingRow {
            visible: Config.o.momoAi !== "off"
            icon: "model_training"
            title: "Model"
            sub: Config.o.momoAi === "anthropic" ? "Empty = claude-haiku-5-5" : "Empty = openai/gpt-4o-mini (OpenRouter). Ollama: e.g. llama3.1"
            TextBox { width: 220; text: Config.o.momoAiModel; placeholderText: "default"; onEditingFinished: Config.set("momoAiModel", text.trim()) }
        }
        SettingRow {
            visible: Config.o.momoAi === "openai"
            icon: "link"
            title: "Base URL"
            sub: "Empty = OpenRouter. DeepSeek: https://api.deepseek.com · Ollama: http://localhost:11434/v1 (no key needed)"
            TextBox { width: 220; text: Config.o.momoAiBase; placeholderText: "https://openrouter.ai/api/v1"; onEditingFinished: Config.set("momoAiBase", text.trim()) }
        }
        SettingRow {
            visible: Config.o.momoAi !== "off"
            icon: "chat"
            title: "Test"
            sub: MomoAi.ready ? "Ask her something only an AI could answer." : "Add a key first."
            Chip { text: "Say hi"; icon: "send"; enabled: MomoAi.ready; onClicked: { MomoBrain.ask("Ek line mein apna intro do"); Momo.openPanel("chat") } }
        }
    }

    SettingGroup {
        title: "Your data"
        SwitchRow {
            icon: "delete_sweep"; title: "Clear chat"; sub: "Tasks and journal stay."
            checked: false; onToggled: MomoBrain.clear()
        }
    }
}
