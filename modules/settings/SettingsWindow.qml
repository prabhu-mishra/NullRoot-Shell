import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"
import "pages"
import "parts"

// NullRoot Settings: the whole desktop without editing a config file.
// Open it from the control centre's gear, the desktop's right-click menu,
// the launcher, or:  qs -p ~/NullRoot-Shell ipc call settings toggle
// Sections, pages and the search live in services/SettingsIndex.qml.
FloatingWindow {
    id: win
    title: "NullRoot Settings"
    visible: Ui.settingsOpen
    implicitWidth: 1000
    implicitHeight: 640
    minimumSize: Qt.size(560, 420)
    // narrow window: the rail shrinks to icons (names show on hover)
    readonly property bool compact: width < 940
    color: Theme.surface

    // closed with the window manager (SUPER + Q, the X…)
    onVisibleChanged: {
        if (!visible) Ui.settingsOpen = false
        else { HyprOpts.refresh(); SettingsIndex.refresh(); query.text = ""; here.restart(); keys.forceActiveFocus() }
    }
    // Hyprland may put it on the workspace where the shell was started
    // (initial workspace tracking); it belongs where you are
    Timer { id: here; interval: 150; onTriggered: Ui.bringSettings() }

    readonly property var page: SettingsIndex.page(Ui.settingsPage)
    readonly property var section: SettingsIndex.sectionOf(page.id)
    readonly property bool searching: query.text.trim() !== ""
    readonly property var results: searching ? SettingsIndex.search(query.text) : []

    function show(id) { query.text = ""; SettingsIndex.target = null; Ui.settingsPage = id; keys.forceActiveFocus() }
    function pick(e) { if (!e) return; query.text = ""; keys.forceActiveFocus(); SettingsIndex.open(e) }

    // a setting to show (from the search or Home): once its page is there
    Connections { target: SettingsIndex; function onTargetChanged() { if (SettingsIndex.target) { find.n = 0; find.restart() } } }
    Timer {
        id: find
        property int n: 0
        interval: 80; repeat: true
        onTriggered: {
            const t = SettingsIndex.target
            if (!t || ++n > 25) { stop(); SettingsIndex.target = null; return }
            if (loader.item?.reveal?.(t.title, t.group)) { stop(); SettingsIndex.target = null }
        }
    }
    Connections { target: SettingsIndex; function onAsk(text) { query.text = text } }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: { if (win.searching) { query.text = ""; keys.forceActiveFocus() } else Ui.settingsOpen = false }
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier
            if (ctrl && e.key === Qt.Key_Q) Ui.settingsOpen = false
            else if (ctrl && (e.key === Qt.Key_F || e.key === Qt.Key_K)) { query.forceActiveFocus(); query.selectAll() }
            else if (ctrl && (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab)) {
                const all = SettingsIndex.pages, i = all.findIndex(p => p.id === win.page.id)
                win.show(all[(i + (e.key === Qt.Key_Tab ? 1 : all.length - 1)) % all.length].id)
            }
            // just start typing
            else if (!ctrl && !(e.modifiers & (Qt.AltModifier | Qt.MetaModifier)) && e.text.length === 1 && e.text > " " && e.text !== "\x7f") {
                query.forceActiveFocus(); query.insert(query.length, e.text)
            }
            else return
            e.accepted = true
        }

        // ── Sections ──
        Rectangle {
            id: rail
            width: win.compact ? 84 : 248
            Behavior on width { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
            clip: true
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            color: Theme.surfaceContainerLow

            Row {
                id: brand
                x: win.compact ? (rail.width - 40) / 2 : 22; y: 18
                spacing: 12
                NullLogo {
                    id: railLogo
                    size: 40
                    blink: win.visible
                    hovered: railHover.hovered
                    HoverHandler { id: railHover }
                    TapHandler { onTapped: railLogo.play() }
                    Connections { target: win; function onVisibleChanged() { if (win.visible) railLogo.play() } }
                }
                Column {
                    visible: !win.compact
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "NullRoot"; font.pixelSize: 17; font.weight: Font.Bold }
                    StyledText { text: "Settings"; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                }
            }

            Flickable {
                anchors { top: brand.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 8 }
                contentHeight: nav.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: nav
                    x: 12
                    width: parent.width - 24
                    spacing: 3
                    Repeater {
                        model: SettingsIndex.sections
                        Rectangle {
                            id: item
                            required property var modelData
                            readonly property bool active: !win.searching && win.section.id === modelData.id
                            width: nav.width
                            height: 56
                            radius: Theme.r(20)
                            color: active ? Theme.secondaryContainer
                                 : ma.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.durShort } }
                            MaterialIcon {
                                id: secIcon
                                x: win.compact ? (item.width - width) / 2 : 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: item.modelData.icon
                                fill: item.active ? 1 : 0
                                color: item.active ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
                            }
                            Column {
                                visible: !win.compact
                                anchors { left: secIcon.right; leftMargin: 14; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                StyledText {
                                    width: parent.width; elide: Text.ElideRight
                                    text: item.modelData.name
                                    font.pixelSize: 14
                                    font.weight: item.active ? Font.DemiBold : Font.Medium
                                    color: item.active ? Theme.colOnSecondaryContainer : Theme.colOnSurface
                                }
                                StyledText {
                                    width: parent.width; elide: Text.ElideRight
                                    text: item.modelData.sub
                                    font.pixelSize: 11; font.weight: Font.Normal
                                    color: item.active ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
                                }
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.show(item.modelData.pages[0].id)
                            }
                            // compact: the name next to the rail while you point at it
                            PopupWindow {
                                visible: win.compact && ma.containsMouse
                                anchor.item: item
                                anchor.rect.x: item.width + 6
                                anchor.rect.y: (item.height - height) / 2
                                implicitWidth: tipText.implicitWidth + 20
                                implicitHeight: 30
                                color: "transparent"
                                Rectangle {
                                    anchors.fill: parent; radius: 15
                                    color: Theme.inverseSurface
                                    StyledText { id: tipText; anchors.centerIn: parent; text: item.modelData.name; font.pixelSize: 12; color: Theme.colInverseOnSurface }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Search, then the section's pages as tabs ──
        Column {
            id: top
            readonly property real side: content.width < 700 ? 20 : 28
            width: Math.min(content.width - 2 * side, 960)
            x: rail.width + Math.max(side, (content.width - width) / 2)
            y: 16
            z: 1
            spacing: 12
            TextBox {
                id: query
                width: parent.width
                implicitHeight: 46
                leftPadding: 48; rightPadding: 48
                placeholderText: "Search settings: dark mode, gaps, charge limit…"
                background: Rectangle {
                    radius: height / 2
                    color: Theme.surfaceContainerHigh
                    border { width: query.activeFocus ? 2 : 0; color: Theme.primary }
                }
                onTextChanged: { list.currentIndex = 0; list.positionViewAtBeginning() }
                onAccepted: win.pick(win.results[list.currentIndex])
                Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                MaterialIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: Theme.colOnSurfaceVariant }
                IconButton {
                    visible: query.text !== ""
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    size: 34; icon: "close"
                    onClicked: { query.text = ""; keys.forceActiveFocus() }
                }
            }
            Flow {
                visible: !win.searching && win.section.pages.length > 1
                width: parent.width
                spacing: 8
                Repeater {
                    model: win.section.pages
                    Chip {
                        required property var modelData
                        icon: modelData.icon
                        text: modelData.name
                        selected: win.page.id === modelData.id
                        onClicked: win.show(modelData.id)
                    }
                }
            }
        }

        // ── Page ──
        Item {
            id: content
            anchors { left: rail.right; right: parent.right; top: parent.top; topMargin: top.y + top.height + 8; bottom: parent.bottom }
            clip: true

            Loader {
                id: loader
                anchors.fill: parent
                visible: !win.searching
                source: "pages/" + win.page.file + ".qml"
                onLoaded: { item.opacity = 0; item.y = 24; enter.restart() }
            }
            ParallelAnimation {
                id: enter
                NumberAnimation { target: loader.item; property: "opacity"; to: 1; duration: Theme.dur(220) }
                NumberAnimation { target: loader.item; property: "y"; to: 0; duration: Theme.dur(420); easing.type: Easing.OutCubic }
            }

            // ── Results ──
            ListView {
                id: list
                visible: win.searching
                x: top.x - rail.width
                width: top.width
                height: parent.height
                topMargin: 4; bottomMargin: 20
                spacing: 4
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                model: win.results
                delegate: Rectangle {
                    id: res
                    required property var modelData
                    required property int index
                    readonly property bool sw: SettingsIndex.isSwitch(modelData)
                    width: list.width
                    height: 62
                    radius: Theme.r(20)
                    color: ListView.isCurrentItem ? Theme.surfaceContainerHigh : resMouse.containsMouse ? Theme.surfaceContainer : Theme.surfaceContainerLow
                    MouseArea { id: resMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.pick(res.modelData) }
                    MaterialIcon { x: 18; anchors.verticalCenter: parent.verticalCenter; text: res.modelData.icon; color: Theme.primary }
                    Column {
                        anchors { left: parent.left; leftMargin: 58; right: end.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 1
                        StyledText { width: parent.width; elide: Text.ElideRight; text: res.modelData.title; font.pixelSize: 15 }
                        StyledText { width: parent.width; elide: Text.ElideRight; text: res.modelData.where; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                    }
                    Item {
                        id: end
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        width: res.sw ? 52 : 24; height: 32
                        M3Switch { visible: res.sw; checked: res.sw && SettingsIndex.isOn(res.modelData); onToggled: SettingsIndex.flip(res.modelData) }
                        MaterialIcon { visible: !res.sw; anchors.centerIn: parent; text: res.modelData.type === "cc" ? "open_in_new" : "chevron_right"; color: Theme.colOnSurfaceVariant }
                    }
                }
            }
            Column {
                visible: win.searching && win.results.length === 0
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 70 }
                width: Math.min(parent.width - 40, 420)
                spacing: 10
                MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "search_off"; size: 44; color: Theme.colOnSurfaceVariant }
                StyledText { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: "Nothing found for “" + query.text.trim() + "”"; font.pixelSize: 16 }
                StyledText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Try one simple word, like wallpaper, text, battery or sound."; font.pixelSize: 13; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
            }
        }
    }
}
