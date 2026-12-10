import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../components"
import "../../services"
import "faces"

// Desktop widgets, drawn just above the wallpaper (under your windows).
// Edit mode (right-click the desktop, the control centre or Settings):
// drag widgets around, change their look, remove them, add new ones.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property bool primary: modelData === Quickshell.screens[0]

    // In edit mode the layer rises above windows so you can see what you arrange.
    WlrLayershell.layer: Ui.widgetEdit ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "nullroot-widgets"
    WlrLayershell.keyboardFocus: Ui.widgetEdit ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Normal
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: primary && Config.o.widgetsEnabled

    readonly property int grid: 8
    readonly property var faceFiles: ({
        text: "TextFace", sticker: "StickerFace", user: "UserFace",
        weather: "WeatherFace", sun: "SunFace", timer: "TimerFace", todo: "TodoFace", network: "NetworkFace",
        thermal: "ThermalFace", photo: "PhotoFace", palette: "PaletteFace", lyrics: "LyricsFace", visualiser: "VisualiserFace",
        github: "GithubFace", fetch: "FetchFace", games: "GamesFace", phone: "PhoneFace", toggles: "TogglesFace"
    })

    // Shade + grid while editing
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: Ui.widgetEdit ? 0.5 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }
    }

    // Right-click on the empty desktop
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton && !Ui.widgetEdit) menu.openAt(m.x, m.y)
            else menu.visible = false
        }
    }

    Item {
        anchors.fill: parent
        focus: Ui.widgetEdit && !Ui.widgetGallery
        Keys.onEscapePressed: Ui.widgetEdit = false
    }

    Repeater {
        model: Widgets.ids

        Item {
            id: holder
            required property string modelData
            readonly property var w: Widgets.get(modelData) ?? ({ id: modelData, type: "", style: "", x: 0, y: 0 })
            // size, from the −/+ buttons in edit mode
            readonly property real sc: Math.max(0.5, Math.min(2.5, w.size ?? 1))
            width: face.item ? face.item.implicitWidth * sc : 0
            height: face.item ? face.item.implicitHeight * sc : 0
            function posX() { return w.x < 0 ? win.width - width + w.x * 60 : Math.min(w.x, Math.max(0, win.width - width)) }
            function posY() { return Math.min(w.y, Math.max(0, win.height - height)) }
            x: posX()
            y: posY()
            z: drag.drag.active ? 10 : 1

            // pop in
            scale: 0.6
            opacity: 0
            Component.onCompleted: { scale = 1; opacity = 1 }
            Behavior on scale { NumberAnimation { duration: Theme.springIn; easing.type: Easing.OutBack; easing.overshoot: Theme.springOvershoot } }
            Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }

            Loader {
                id: face
                scale: holder.sc
                transformOrigin: Item.TopLeft
                sourceComponent: {
                    if (Widgets.hiddenByMode(holder.w.type)) return null      // Developer / Lite mode
                    switch (holder.w.type) {
                    case "clock": return clockC
                    case "calendar": return calendarC
                    case "media": return mediaC
                    case "system": return systemC
                    case "progress": return progressC
                    case "battery": return batteryC
                    case "note": return noteC
                    }
                    if (win.faceFiles[holder.w.type]) return fileC
                    return holder.w.type.startsWith("plugin:") && Plugins.isEnabled(holder.pluginId) ? pluginC : null
                }
            }
            Component { id: clockC;    ClockFace { style: holder.w.style; widget: holder.w } }
            Component { id: calendarC; CalendarFace { style: holder.w.style } }
            Component { id: mediaC;    MediaFace { style: holder.w.style } }
            Component { id: systemC;   SystemFace { style: holder.w.style } }
            Component { id: progressC; ProgressFace { style: holder.w.style } }
            Component { id: batteryC;  BatteryFace { style: holder.w.style } }
            Component { id: noteC;     NoteFace { widget: holder.w; style: holder.w.style } }
            // the newer widgets: one file each, given their look and their saved data
            Component {
                id: fileC
                Loader {
                    source: "faces/" + win.faceFiles[holder.w.type] + ".qml"
                    onLoaded: {
                        item.style = Qt.binding(() => holder.w.style)
                        if (item.hasOwnProperty("widget")) item.widget = Qt.binding(() => holder.w)
                    }
                }
            }
            readonly property string pluginId: w.type.startsWith("plugin:") ? w.type.slice(7) : ""
            Component {
                id: pluginC
                Loader {
                    // the plugin list is scanned in the background, so at startup the file may not
                    // be known yet: load it as soon as it is (and again if it changes)
                    readonly property string url: Plugins.file(Plugins.find(holder.pluginId), "desktop")
                    function load() { if (url) setSource(url, { plugin: Plugins.api(holder.pluginId) }) }
                    onUrlChanged: load()
                    Component.onCompleted: load()
                    onStatusChanged: if (status === Loader.Error) Plugins.markFailed(holder.pluginId, "desktop")
                }
            }

            // options this widget has for its current look (Widgets.kinds[].options)
            readonly property var opts: (Widgets.kind(w.type)?.options ?? []).filter(o => !o.styles || o.styles.includes(w.style))
            Rectangle {
                id: optsBox
                visible: false
                z: 20
                x: 0; y: holder.height + 10
                width: Math.max(240, optsCol.implicitWidth + 24)
                height: optsCol.implicitHeight + 20
                radius: Theme.r(18)
                color: Theme.surfaceContainerHigh
                border.width: 1
                border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
                Connections { target: Ui; function onWidgetEditChanged() { if (!Ui.widgetEdit) optsBox.visible = false } }
                Column {
                    id: optsCol
                    x: 12; y: 10
                    spacing: 8
                    Repeater {
                        model: holder.opts
                        Column {
                            id: opt
                            required property var modelData
                            spacing: 4
                            StyledText { text: opt.modelData.name; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.primary }
                            Flow {
                                width: 320; spacing: 4
                                Repeater {
                                    model: opt.modelData.values
                                    Chip {
                                        required property var modelData
                                        size: 28; text: modelData.label
                                        selected: (holder.w[opt.modelData.key] ?? opt.modelData.values[0].v) === modelData.v
                                        onClicked: { const c = {}; c[opt.modelData.key] = modelData.v; Widgets.update(holder.w.id, c) }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── edit mode: outline, drag, look, remove ──
            Rectangle {
                anchors { fill: parent; margins: -6 }
                visible: Ui.widgetEdit
                radius: Theme.radiusXL + 6
                color: drag.containsMouse ? Theme.withAlpha(Theme.primary, 0.08) : "transparent"
                border.width: 2
                border.color: drag.drag.active ? Theme.primary : Theme.withAlpha(Theme.primary, 0.6)
            }
            MouseArea {
                id: drag
                anchors.fill: parent
                enabled: Ui.widgetEdit
                hoverEnabled: true
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: holder
                drag.threshold: 2
                drag.minimumX: 0; drag.maximumX: win.width - holder.width
                drag.minimumY: 0; drag.maximumY: win.height - holder.height
                onReleased: {
                    const snap = v => Math.round(v / win.grid) * win.grid
                    Widgets.update(holder.w.id, { x: snap(holder.x), y: snap(holder.y) })
                    holder.x = Qt.binding(holder.posX)       // dragging broke the bindings
                    holder.y = Qt.binding(holder.posY)
                }
            }
            Row {
                visible: Ui.widgetEdit
                anchors { right: parent.right; top: parent.top; margins: -14 }
                spacing: 4
                z: 5
                IconButton { size: 30; style: "tonal"; icon: "remove"; onClicked: Widgets.update(holder.w.id, { size: Math.max(0.5, Math.round((holder.sc - 0.1) * 10) / 10) }) }
                IconButton { size: 30; style: "tonal"; icon: "add"; onClicked: Widgets.update(holder.w.id, { size: Math.min(2.5, Math.round((holder.sc + 0.1) * 10) / 10) }) }
                IconButton {
                    size: 30; style: "tonal"; icon: "tune"
                    visible: holder.opts.length > 0
                    onClicked: optsBox.visible = !optsBox.visible
                }
                IconButton {
                    size: 30; style: "tonal"; icon: "palette"
                    visible: (Widgets.kind(holder.w.type)?.styles.length ?? 0) > 1
                    onClicked: Widgets.cycleStyle(holder.w.id)
                }
                IconButton { size: 30; style: "filled"; icon: "close"; onClicked: Widgets.remove(holder.w.id) }
            }
        }
    }

    // ── edit toolbar: add widgets, reset, done ──
    Rectangle {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        y: Ui.widgetEdit && !Ui.widgetGallery ? parent.height - height - 20 : parent.height + 10
        Behavior on y { NumberAnimation { duration: Theme.springIn; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        width: Math.min(parent.width - 32, bar.implicitWidth + 24)
        height: 64
        radius: 32
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.6)
        visible: y < win.height

        Flickable {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            contentWidth: bar.implicitWidth
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Row {
                id: bar
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Chip { icon: "add"; text: "Add widgets"; filled: true; onClicked: Ui.widgetGallery = true }
                Rectangle { width: 1; height: 32; color: Theme.outlineVariant; anchors.verticalCenter: parent.verticalCenter }
                Chip { icon: "restart_alt"; text: "Reset"; onClicked: Widgets.resetLayout() }
                Chip { icon: "check"; text: "Done"; onClicked: Ui.widgetEdit = false }
            }
        }
    }

    // ── desktop right-click menu ──
    Rectangle {
        id: menu
        visible: false
        width: 220
        height: menuCol.implicitHeight + 12
        radius: Theme.radiusLarge
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.6)
        z: 100
        function openAt(px, py) {
            x = Math.min(px, win.width - width - 8)
            y = Math.min(py, win.height - height - 8)
            visible = true
        }
        Column {
            id: menuCol
            anchors { fill: parent; margins: 6 }
            Repeater {
                model: [
                    { icon: "add_box", text: "Add widgets", act: () => Ui.widgetGallery = true },
                    { icon: "widgets", text: "Edit widgets", act: () => Ui.widgetEdit = true },
                    { icon: "wallpaper", text: "Change wallpaper", act: () => Ui.open("wallpaper") },
                    { icon: "settings", text: "NullRoot Settings", act: () => Ui.openSettings("appearance") },
                    { icon: "refresh", text: "Reload shell", act: () => Ui.reloadShell() }
                ]
                Rectangle {
                    required property var modelData
                    width: menuCol.width; height: 40
                    radius: Theme.radiusMedium
                    color: ma.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                    Row {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 12
                        MaterialIcon { text: modelData.icon; color: Theme.colOnSurfaceVariant }
                        StyledText { text: modelData.text; font.pixelSize: 14 }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { menu.visible = false; modelData.act() }
                    }
                }
            }
        }
    }

    // ── add widgets: the panel from the left ──
    Gallery {
        anchors.fill: parent
        z: 200
        focus: Ui.widgetGallery
    }
}
