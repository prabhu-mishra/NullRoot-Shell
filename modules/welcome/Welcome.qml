import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// First start: a short tour. Look, keys, the useful extras. Shown once
// (Config welcomeDone); again with:  qs -p ~/NullRoot-Shell ipc call welcome open
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-welcome"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    property int step: 0
    readonly property int steps: 4
    property var keys: []
    function finish() { Config.set("welcomeDone", true); Ui.close() }

    Springy {
        id: spring
        open: Ui.panel === "welcome"
        onOpenChanged: if (open) { win.step = 0; keyReader.running = true; focusItem.forceActiveFocus() }
    }
    // first start
    Timer { running: !Config.o.welcomeDone; interval: 2500; onTriggered: if (!Config.o.welcomeDone && Ui.panel === "") Ui.open("welcome") }
    Process {
        id: keyReader
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/keybinds.py"]
        stdout: StdioCollector { onStreamFinished: {
            try {
                const want = ["Launcher", "Terminal", "Close window", "Control centre", "Clipboard history", "Keyboard shortcuts", "Lock screen", "Momo"]
                const all = JSON.parse(text)
                win.keys = want.map(w => all.find(b => b.what.toLowerCase().startsWith(w.toLowerCase()))).filter(Boolean)
            } catch (e) {} } }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.55 * Math.min(1, spring.value)
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 48, 760)
        height: 520
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1 - spring.value) * 30
        opacity: Math.min(1, spring.value)
        scale: 0.94 + 0.06 * spring.value
        radius: Theme.r(36)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)

        Item {
            id: focusItem
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) win.finish()
                else if (e.key === Qt.Key_Right || e.key === Qt.Key_Return) { if (win.step < win.steps - 1) win.step++; else win.finish() }
                else if (e.key === Qt.Key_Left && win.step > 0) win.step--
            }
        }

        // pages slide sideways
        Item {
            id: pages
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: footer.top; margins: 36 }
            clip: true
            Row {
                x: -win.step * pages.width
                Behavior on x { NumberAnimation { duration: Theme.dur(520); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }

                // 1 · hello
                Column {
                    width: pages.width; height: pages.height
                    spacing: 18
                    topPadding: 30
                    LoadingIndicator { anchors.horizontalCenter: parent.horizontalCenter; width: 110; height: 110; running: win.visible && win.step === 0 }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "Welcome to NullRoot"; font.pixelSize: 34; font.weight: Font.Black }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width * 0.8
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: "A desktop that takes its colours from your wallpaper, with Momo, your little companion, keeping you company. A minute here sets up the basics."
                        font.pixelSize: 15; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                    }
                }

                // 2 · look
                Column {
                    width: pages.width; height: pages.height
                    spacing: 14
                    StyledText { text: "Pick a look"; font.pixelSize: 26; font.weight: Font.Bold }
                    StyledText { text: "Change it any time in Settings → Theme & colours (Super + I)."; color: Theme.colOnSurfaceVariant; font.pixelSize: 13 }
                    Row {
                        spacing: 8
                        Chip { icon: "dark_mode"; text: "Dark"; filled: Config.o.darkMode; onClicked: Config.set("darkMode", true) }
                        Chip { icon: "light_mode"; text: "Light"; filled: !Config.o.darkMode; onClicked: Config.set("darkMode", false) }
                    }
                    Flow {
                        width: parent.width
                        spacing: 8
                        Chip { icon: "wallpaper"; text: "Your wallpaper"; filled: !Config.o.theme; onClicked: Themes.reset() }
                        Repeater {
                            model: Themes.list
                            Chip { required property var modelData; icon: modelData.icon; text: modelData.name; filled: Config.o.theme === modelData.id; onClicked: Themes.apply(modelData.id) }
                        }
                    }
                    Chip { icon: "image"; text: "Choose a wallpaper"; onClicked: Ui.open("wallpaper") }
                }

                // 3 · keys
                Column {
                    width: pages.width; height: pages.height
                    spacing: 12
                    StyledText { text: "The keys you'll use most"; font.pixelSize: 26; font.weight: Font.Bold }
                    StyledText { text: "All of them, any time: Super + K."; color: Theme.colOnSurfaceVariant; font.pixelSize: 13 }
                    Grid {
                        columns: 2
                        columnSpacing: 24; rowSpacing: 8
                        Repeater {
                            model: win.keys
                            Row {
                                required property var modelData
                                width: (pages.width - 24) / 2
                                spacing: 6
                                StyledText { width: parent.width - kc.width - 6; text: modelData.what; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 14 }
                                Row {
                                    id: kc
                                    spacing: 4
                                    Repeater {
                                        model: modelData.keys.split(" + ")
                                        Rectangle {
                                            required property string modelData
                                            height: 28; width: Math.max(28, kt.implicitWidth + 14); radius: Theme.r(8)
                                            color: modelData === "Super" ? Theme.primary : Theme.surfaceContainerHighest
                                            StyledText { id: kt; anchors.centerIn: parent; text: modelData; font.pixelSize: 12; font.weight: Font.DemiBold
                                                         color: modelData === "Super" ? Theme.colOnPrimary : Theme.colOnSurface }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 4 · extras
                Column {
                    width: pages.width; height: pages.height
                    spacing: 12
                    StyledText { text: "A few good extras"; font.pixelSize: 26; font.weight: Font.Bold }
                    StyledText { text: "Each one is optional and lives in Settings."; color: Theme.colOnSurfaceVariant; font.pixelSize: 13 }
                    Repeater {
                        model: [
                            { icon: "pets", t: "Momo, your companion", s: "Reminders, timers, questions. Super + M", act: () => Momo.openPanel() },
                            { icon: "history", t: "Snapshots", s: "Undo a bad update from the boot menu", act: () => Ui.openSettings("system") },
                            { icon: "captive_portal", t: "Web apps", s: "WhatsApp, ChatGPT, YouTube… as apps", act: () => Ui.openSettings("webapps") },
                            { icon: "smartphone", t: "Your phone", s: "Notifications, files, battery via KDE Connect", act: () => { Ui.ccPage = "phones"; Ui.open("cc") } },
                            { icon: "apps", t: "Install apps", s: "Search repos and the AUR. Super + Shift + I", act: () => Ui.open("packages") }
                        ]
                        Rectangle {
                            required property var modelData
                            width: pages.width; height: 52
                            radius: Theme.r(18)
                            color: em.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                            MouseArea { id: em; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Config.set("welcomeDone", true); modelData.act() } }
                            Row {
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                spacing: 14
                                MaterialIcon { text: modelData.icon; fill: 1; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    StyledText { text: modelData.t; font.pixelSize: 14; font.weight: Font.DemiBold }
                                    StyledText { text: modelData.s; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                                }
                            }
                            MaterialIcon {
                                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                text: "chevron_right"; color: Theme.colOnSurfaceVariant
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 28 }
            height: 48
            WavyProgress {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 180
                value: (win.step + 1) / win.steps
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8
                Chip { visible: win.step === 0; text: "Skip"; onClicked: win.finish() }
                Chip { visible: win.step > 0; icon: "arrow_back"; text: "Back"; onClicked: win.step-- }
                Chip {
                    filled: true
                    icon: win.step === win.steps - 1 ? "check" : "arrow_forward"
                    text: win.step === win.steps - 1 ? "Start" : "Next"
                    onClicked: win.step < win.steps - 1 ? win.step++ : win.finish()
                }
            }
        }
    }
}
