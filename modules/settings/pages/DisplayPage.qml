import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

Page {
    title: "Screen"
    sub: "Make things bigger or smaller, set up screens, and warm the colours at night."

    SettingGroup {
        title: "Size"
        ChoiceRow {
            id: scaleRow
            readonly property var mon: HyprOpts.monitors[0] ?? null
            readonly property var choices: HyprOpts.scaleChoices(mon)
            icon: "aspect_ratio"
            title: "Everything on the screen"
            find: "Everything on the screen | size scale desktop layout"
            sub: choices.length < 2 && mon
                 ? "This screen (" + mon.width + " × " + mon.height + ") can't be scaled to a size in between: Hyprland needs a scale that divides it into whole pixels, and the next one is 2x, which is too big. It stays at 1x."
                 : Config.o.displayScale > 0
                 ? "Your desktop is " + (mon ? HyprOpts.logicalSize(mon, Config.o.displayScale) : "…")
                 : "Using the size from hyprland.lua (" + (mon?.scale ?? 1) + "x)"
            current: Config.o.displayScale > 0 && mon ? Math.round(HyprOpts.cleanScale(mon.width, mon.height, Config.o.displayScale) * 1000) / 1000 : 0
            changed: Config.o.displayScale !== 0
            onReset: HyprOpts.setScale(0)
            options: choices.length < 2 ? [] : choices.map(v => ({ label: (Math.round(v * 100) / 100) + "x", value: v }))
            onChosen: v => HyprOpts.setScale(v)
        }

        // the shell itself (bar, notch, panels, Settings): a Qt scale factor it
        // starts with (system/hyprland/nullroot.lua, scripts/selfupdate.sh)
        ChoiceRow {
            readonly property real now: Number(Quickshell.env("QT_SCALE_FACTOR") || 1)
            icon: "zoom_in_map"
            title: "Only NullRoot"
            find: "Only NullRoot | size bar panels"
            sub: "The bar, notch, panels and Settings, bigger or smaller (your apps stay the same). The shell restarts to change it."
            current: Math.round(now * 100) / 100
            changed: Math.abs(now - 1) > 0.01
            onReset: chosen(1)
            options: [{ label: "80%", value: 0.8 }, { label: "90%", value: 0.9 }, { label: "100%", value: 1 }, { label: "110%", value: 1.1 }, { label: "125%", value: 1.25 }]
            onChosen: v => Quickshell.execDetached(["sh", "-c",
                'f="${XDG_STATE_HOME:-$HOME/.local/state}/nullroot/shell-size"; mkdir -p "${f%/*}"; '
                + 'if [ "$2" = 1 ]; then rm -f "$f"; else echo "$2" > "$f"; fi; '
                + 'out=$(bash "$1/scripts/selfupdate.sh" restart 2>&1) || notify-send -u critical -a NullRoot "The shell didn\'t restart" "$out"',
                "_", Quickshell.shellDir, String(v)])
        }

        // text in apps: GTK, browsers and Electron follow GNOME's text scaling,
        // Qt apps the font size in qt6ct (scripts/textsize.py)
        ChoiceRow {
            id: textRow
            property real factor: 1
            property bool saved: true
            icon: "format_size"
            title: "Only the text in apps"
            find: "Only the text in apps | text size font"
            sub: !saved ? "The size didn't stick: install the dconf package (sudo pacman -S dconf) and choose again."
                 : "Bigger or smaller text in your apps, without changing anything else. Apps that are open may need a restart."
            current: Math.round(factor * 100) / 100
            changed: Math.abs(factor - 1) > 0.01
            onReset: textSet.go(1)
            options: [{ label: "85%", value: 0.85 }, { label: "90%", value: 0.9 }, { label: "100%", value: 1 }, { label: "110%", value: 1.1 }, { label: "125%", value: 1.25 }, { label: "150%", value: 1.5 }]
            onChosen: v => textSet.go(v)
            Process {
                running: true
                command: ["python3", "-I", Quickshell.shellDir + "/scripts/textsize.py", "get"]
                stdout: StdioCollector { onStreamFinished: { try { textRow.factor = JSON.parse(text).factor } catch (e) {} } }
            }
            Process {
                id: textSet
                function go(v) { if (running) return; command = ["python3", "-I", Quickshell.shellDir + "/scripts/textsize.py", "set", String(v)]; textRow.factor = v; running = true }
                stdout: StdioCollector { onStreamFinished: { try { const r = JSON.parse(text); textRow.saved = r.saved; textRow.factor = r.saved ? r.factor : textRow.factor } catch (e) {} } }
            }
        }
    }

    SettingGroup {
        title: "Screens"
        Component.onCompleted: Screens.refresh()

        // the layout: drag a screen next to another (it snaps to the nearest edge)
        Item {
            id: map
            visible: Screens.list.length > 0
            width: parent.width; height: 190
            readonly property var mons: Screens.list.filter(m => !m.disabled)
            readonly property var box: {
                let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
                for (const m of mons) { const w = m.width / m.scale, h = m.height / m.scale
                    x0 = Math.min(x0, m.x); y0 = Math.min(y0, m.y); x1 = Math.max(x1, m.x + w); y1 = Math.max(y1, m.y + h) }
                return { x: x0, y: y0, w: Math.max(1, x1 - x0), h: Math.max(1, y1 - y0) }
            }
            readonly property real k: Math.min((width - 40) / box.w, (height - 30) / box.h) * (mons.length > 1 ? 0.8 : 0.7)
            readonly property real ox: (width - box.w * k) / 2
            readonly property real oy: (height - box.h * k) / 2
            Rectangle { anchors.fill: parent; radius: Theme.r(20); color: Theme.surfaceContainerLow }
            Repeater {
                model: map.mons
                Rectangle {
                    id: mon
                    required property var modelData
                    readonly property real lw: modelData.width / modelData.scale
                    readonly property real lh: modelData.height / modelData.scale
                    readonly property bool turned: (modelData.transform % 2) === 1
                    x: map.ox + (modelData.x - map.box.x) * map.k
                    y: map.oy + (modelData.y - map.box.y) * map.k
                    width: (turned ? lh : lw) * map.k; height: (turned ? lw : lh) * map.k
                    radius: Theme.r(12)
                    color: drag.drag.active ? Theme.primaryContainer : Theme.secondaryContainer
                    border.width: modelData.focused ? 2 : 0
                    border.color: Theme.primary
                    Column {
                        anchors.centerIn: parent
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.colOnSecondaryContainer }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.width + "×" + modelData.height; font.pixelSize: 11; color: Theme.colOnSecondaryContainer }
                    }
                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        enabled: map.mons.length > 1
                        cursorShape: enabled ? Qt.OpenHandCursor : Qt.ArrowCursor
                        drag.target: mon
                        onReleased: {
                            // back to real pixels, then snap to the closest edge of another screen
                            let nx = (mon.x - map.ox) / map.k + map.box.x, ny = (mon.y - map.oy) / map.k + map.box.y
                            const w = mon.width / map.k, h = mon.height / map.k
                            let best = null, bd = 1e9
                            for (const o of map.mons) {
                                if (o.name === mon.modelData.name) continue
                                const ow = (o.transform % 2 ? o.height : o.width) / o.scale, oh = (o.transform % 2 ? o.width : o.height) / o.scale
                                for (const c of [{ x: o.x + ow, y: ny }, { x: o.x - w, y: ny }, { x: nx, y: o.y + oh }, { x: nx, y: o.y - h }]) {
                                    const d = Math.hypot(c.x - nx, c.y - ny)
                                    if (d < bd) { bd = d; best = c }
                                }
                            }
                            if (best) { nx = best.x; ny = best.y }
                            Screens.change(mon.modelData.name, { x: Math.round(nx), y: Math.round(ny) })
                        }
                    }
                }
            }
            StyledText {
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 6 }
                text: map.mons.length > 1 ? "Drag a screen to move it" : "One screen"
                font.pixelSize: 11; color: Theme.colOnSurfaceVariant
            }
        }

        Repeater {
            model: Screens.list
            SettingRow {
                id: srow
                required property var modelData
                icon: "desktop_windows"
                title: modelData.name + (modelData.description ? "  ·  " + modelData.description : "")
                sub: modelData.width + " × " + modelData.height + " at " + Math.round(modelData.refreshRate) + " Hz · scale "
                     + (Math.round(modelData.scale * 100) / 100) + "x"
                wide: true
                changed: !!Screens.saved[modelData.name]
                onReset: Screens.reset(modelData.name)
                Column {
                    width: parent.width
                    spacing: 8
                    Flow {
                        width: parent.width; spacing: 6
                        Repeater {
                            model: Screens.modes(srow.modelData)
                            Chip {
                                required property var modelData
                                size: 32
                                text: modelData.w + "×" + modelData.h + " · " + Math.round(modelData.hz) + " Hz"
                                selected: Screens.current(srow.modelData) === modelData.id
                                onClicked: Screens.change(srow.modelData.name, { mode: modelData.id })
                            }
                        }
                    }
                    Flow {
                        width: parent.width; spacing: 6
                        StyledText { text: "Rotate"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; height: 32; verticalAlignment: Text.AlignVCenter; rightPadding: 4 }
                        Repeater {
                            model: [{ t: "Normal", v: 0 }, { t: "90°", v: 1 }, { t: "180°", v: 2 }, { t: "270°", v: 3 }]
                            Chip {
                                required property var modelData
                                size: 32; text: modelData.t
                                selected: (srow.modelData.transform ?? 0) === modelData.v
                                onClicked: Screens.change(srow.modelData.name, { transform: modelData.v })
                            }
                        }
                    }
                    Flow {
                        visible: Screens.list.length > 1
                        width: parent.width; spacing: 6
                        StyledText { text: "Show"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant; height: 32; verticalAlignment: Text.AlignVCenter; rightPadding: 4 }
                        Chip { size: 32; text: "Its own desktop"; selected: !srow.modelData.mirrorOf || srow.modelData.mirrorOf === "none"
                               onClicked: Screens.change(srow.modelData.name, { mirror: "" }) }
                        Repeater {
                            model: Screens.list.filter(o => o.name !== srow.modelData.name)
                            Chip {
                                required property var modelData
                                size: 32; text: "Mirror " + modelData.name
                                selected: srow.modelData.mirrorOf === modelData.name
                                onClicked: Screens.change(srow.modelData.name, { mirror: modelData.name })
                            }
                        }
                    }
                }
            }
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.Wrap
        text: "Hyprland needs a scale that divides your screen into whole pixels, so only the sizes your screen can take are shown. The ↶ arrow goes back to your hyprland.lua."
        color: Theme.colOnSurfaceVariant
        font.pixelSize: 12
    }

    SettingGroup {
        title: "Night light"
        SwitchRow {
            icon: "nightlight"
            title: "Night light"
            sub: NightLight.active ? (Config.o.nightLight ? "On" : "On by schedule") : "Warmer colours, easier on the eyes at night."
            checked: NightLight.active
            onToggled: NightLight.toggle()
        }
        SliderRow {
            key: "nightTemp"
            icon: "thermostat"
            title: "Warmth"
            from: 2500; to: 6000; stepSize: 100
            format: v => Math.round(v) + " K"
        }
        ChoiceRow {
            key: "nightSchedule"
            icon: "schedule"
            title: "Turn on by itself"
            sub: Config.o.nightSchedule === "sun" && !Weather.hasPlace ? "Sunset to sunrise needs your place: set it under Weather below." : ""
            options: [
                { label: "Never", value: "none", icon: "block" },
                { label: "Set times", value: "custom", icon: "schedule" },
                { label: "Sunset to sunrise", value: "sun", icon: "wb_twilight" }
            ]
        }
        SettingRow {
            visible: Config.o.nightSchedule === "custom"
            icon: "more_time"
            title: "From – to"
            Row {
                spacing: 8
                TextBox { width: 90; text: Config.o.nightFrom; inputMask: "99:99"; onEditingFinished: Config.set("nightFrom", text) }
                StyledText { anchors.verticalCenter: parent.verticalCenter; text: "to" }
                TextBox { width: 90; text: Config.o.nightTo; inputMask: "99:99"; onEditingFinished: Config.set("nightTo", text) }
            }
        }
    }
}
