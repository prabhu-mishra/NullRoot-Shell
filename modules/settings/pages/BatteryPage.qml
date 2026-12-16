import QtQuick
import QtQuick.Shapes
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    id: page
    title: "Power & battery"
    sub: "Make your battery last, and choose when the screen turns off."

    readonly property string setupScript: decodeURIComponent(
        Qt.resolvedUrl("../../../scripts/battery-setup.sh").toString().replace(/^file:\/\//, ""))
    readonly property color healthColor: Battery.health >= 0.8 ? Theme.primary
                                       : Battery.health >= 0.65 ? Theme.tertiary : Theme.errorColor

    // ── health hero ──
    Rectangle {
        visible: Battery.present
        width: parent.width
        height: 170
        radius: Theme.r(28)
        color: Theme.surfaceContainerLow

        Item {
            id: ring
            x: 24; anchors.verticalCenter: parent.verticalCenter
            width: 128; height: 128
            WavyCircle {
                anchors.fill: parent
                thickness: 12; amplitude: 3.0
                color: page.healthColor
                value: Battery.health
                    wavy: false
            }
            Column {
                anchors.centerIn: parent
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(Battery.health * 100) + "%"; font.pixelSize: 28; font.weight: Font.Bold; color: page.healthColor }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "health"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
            }
        }
        Column {
            anchors { left: ring.right; leftMargin: 24; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
            spacing: 4
            StyledText { text: Battery.healthLabel; font.pixelSize: 24; font.weight: Font.Bold }
            StyledText {
                width: parent.width; wrapMode: Text.Wrap
                text: "Holds " + Battery.energyFull.toFixed(1) + " Wh of the " + Battery.energyDesign.toFixed(1)
                      + " Wh it had when new (" + Math.round((1 - Battery.health) * 100) + "% worn)."
                font.pixelSize: 14; font.weight: Font.Normal
                color: Theme.colOnSurfaceVariant
            }
            WavyProgress {
                width: parent.width; thickness: 6; wavy: false
                trackColor: Theme.surfaceContainerHighest
                color: page.healthColor
                value: Battery.health
            }
        }
    }

    // ── charge limit ──
    SettingGroup {
        visible: Battery.limitSupported
        title: "Charge limit"

        ChoiceRow {
            icon: "battery_saver"
            title: "Stop charging at"
            sub: !Battery.limitWritable ? "Needs a one-time setup first (below)."
                 : Battery.limit < 100 && Battery.status !== "Discharging" && Battery.capacity > Battery.limit + 1
                   ? "Set to " + Battery.limit + "%, and the battery is at " + Math.round(Battery.capacity) + "% from before. It isn't charging; the laptop runs on the charger. Use it unplugged below " + Battery.limit + "% once and from then on it stops there."
                 : Battery.limit < 100 ? "Charging stops at " + Battery.limit + "%. Keeping a battery below full slows down wear."
                 : "Charging all the way to 100%."
            enabled: Battery.limitWritable
            opacity: Battery.limitWritable ? 1 : 0.5
            current: Config.o.chargeLimit > 0 ? Config.o.chargeLimit : Battery.limit
            changed: Config.o.chargeLimit > 0 && Config.o.chargeLimit !== 100
            onReset: Battery.setLimit(100)
            options: [
                { label: "60%", value: 60 },
                { label: "80%", value: 80, icon: "favorite" },
                { label: "90%", value: 90 },
                { label: "100%", value: 100 }
            ]
            onChosen: v => Battery.setLimit(v)
        }

        SettingRow {
            visible: !Battery.limitWritable
            icon: "admin_panel_settings"
            title: "Allow NullRoot to set the limit"
            sub: "Asks for your password once, in a terminal. After that it works without a password, and the limit comes back after every reboot."
            Chip {
                text: "Set up"; icon: "key"; filled: true
                onClicked: Quickshell.execDetached(["kitty", "--title", "NullRoot battery setup", "sh", "-c",
                    `"${page.setupScript}"; echo; read -p "Press Enter to close" _`])
            }
        }
    }

    // ── details ──
    SettingGroup {
        visible: Battery.present
        title: "Right now"
        find: "Right now | battery status cycles voltage power draw"
        Repeater {
            model: [
                { icon: "battery_full", t: "Charge", v: Math.round(Battery.capacity) + "% · " + Battery.energyNow.toFixed(1) + " Wh" },
                { icon: "power", t: "Status", v: Battery.status === "Not charging" ? "Plugged in, not charging (limit reached)" : Battery.status === "Full" ? "Full, running on the charger" : Battery.status },
                { icon: "bolt", t: Battery.status === "Charging" ? "Charging at" : "Power draw",
                  v: Battery.powerNow > 0.05 ? Battery.powerNow.toFixed(1) + " W" : "–" },
                { icon: "electric_meter", t: "Voltage", v: Battery.voltage.toFixed(2) + " V" },
                { icon: "autorenew", t: "Charge cycles", v: Battery.cycles > 0 ? String(Battery.cycles) : "" },
                { icon: "memory", t: "Battery", v: [Battery.maker, Battery.model].filter(Boolean).join(" ") }
            ]
            SettingRow {
                required property var modelData
                visible: !!modelData.v
                icon: modelData.icon
                title: modelData.t
                StyledText { text: modelData.v; font.pixelSize: 14; color: Theme.colOnSurfaceVariant }
            }
        }
    }

    SettingGroup {
        visible: !Battery.present
        SettingRow { icon: "power"; title: "No battery"; sub: "This computer runs on mains power." }
    }

    StyledText {
        visible: Battery.limitSupported
        width: parent.width
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Theme.colOnSurfaceVariant
        text: "Tip: 80% is the sweet spot if your laptop stays plugged in most of the day. Pick 100% before a trip."
    }

    SettingGroup {
        title: "When you're away"
        SliderRow {
            key: "idleSaver"
            icon: "animation"
            title: "Screensaver after"
            sub: "Expressive shapes and a wandering clock. Any key or mouse move ends it."
            from: 0; to: 30; stepSize: 1
            format: v => v <= 0 ? "Never" : Math.round(v) + " min"
        }
        SettingRow {
            icon: "play_circle"
            title: "Preview the screensaver"
            sub: "Move the mouse or press a key to come back."
            clickable: true
            onClicked: { Ui.settingsOpen = false; Idle.showSaver() }
            MaterialIcon { text: "chevron_right"; color: Theme.colOnSurfaceVariant }
        }
        SliderRow {
            key: "idleLock"
            icon: "lock_clock"
            title: "Lock after"
            from: 0; to: 30; stepSize: 1
            format: v => v <= 0 ? "Never" : Math.round(v) + " min"
        }
        SliderRow {
            key: "idleScreenOff"
            icon: "monitor"
            title: "Screen off after"
            from: 0; to: 60; stepSize: 1
            format: v => v <= 0 ? "Never" : Math.round(v) + " min"
        }
        SliderRow {
            key: "idleSuspend"
            icon: "bedtime"
            title: "Sleep after"
            from: 0; to: 120; stepSize: 5
            format: v => v <= 0 ? "Never" : Math.round(v) + " min"
        }
        SwitchRow {
            key: "idleMedia"
            icon: "play_circle"
            title: "Stay awake while media plays"
            sub: "Music or a video playing counts as being here."
        }
        SwitchRow {
            icon: "coffee"
            title: "Caffeine"
            sub: "Keep the computer awake until you turn it off. Also in the control centre."
            checked: Idle.caffeine
            onToggled: Idle.toggleCaffeine()
        }
    }
}
