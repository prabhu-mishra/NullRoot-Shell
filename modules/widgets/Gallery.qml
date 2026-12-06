import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"

// Add widgets: a panel that slides in from the left. Pick a category, see
// every look of every widget in it, live. Click one to add it, or hold it and
// drag it onto the desktop to put it exactly there.
Item {
    id: root
    property bool open: Ui.widgetGallery
    property string cat: Widgets.categories[0]?.id ?? "time"
    readonly property var category: Widgets.categories.find(c => c.id === cat) ?? Widgets.categories[0]
    property string query: ""
    Connections { target: Ui; function onGalleryCatChanged() { if (Ui.galleryCat) { root.cat = Ui.galleryCat; Ui.galleryCat = "" } } }

    // every face, by widget type
    readonly property var files: ({
        clock: "ClockFace", calendar: "CalendarFace", media: "MediaFace", system: "SystemFace", progress: "ProgressFace",
        battery: "BatteryFace", note: "NoteFace", text: "TextFace", sticker: "StickerFace", user: "UserFace",
        weather: "WeatherFace", sun: "SunFace", timer: "TimerFace", todo: "TodoFace", network: "NetworkFace",
        thermal: "ThermalFace", photo: "PhotoFace", palette: "PaletteFace", lyrics: "LyricsFace", visualiser: "VisualiserFace",
        github: "GithubFace", fetch: "FetchFace", games: "GamesFace", phone: "PhoneFace", toggles: "TogglesFace"
    })
    readonly property var styleNames: ({
        digital: "Digital", stacked: "Stacked", analog: "Analog", shape: "Shape", world: "World", pixel: "Pixel", quote: "With a quote",
        month: "Month", week: "Week + agenda", today: "Today", card: "Card", disc: "Disc", pill: "Pill", rings: "Rings", bars: "Bars",
        graph: "Graph", year: "Year in dots", ring: "Ring", bar: "Bar", yellow: "Yellow", primary: "Accent", tertiary: "Second accent",
        now: "Right now", hourly: "Next hours", arc: "Sun arc", times: "Times", cookie: "Pomodoro", list: "List", focus: "Just the next",
        compact: "Compact", detail: "Detailed", polaroid: "Polaroid", shapes: "Shapes", tones: "Tones", karaoke: "Karaoke",
        mirror: "Mirror", wave: "Wave", dots: "Dots", aurora: "Aurora", streak: "Streak", terminal: "Terminal", shelf: "Shelf",
        hero: "Last played", tiles: "Tiles", plain: "Plain", outline: "Outline", round: "Round", tilted: "Tilted", minimal: "Minimal",
        default: "Default"
    })
    // what a preview shows before you've made it yours
    function sample(type, style) {
        const t = { text: "Your words here", note: "A note to yourself", sticker: Wallpapers.still, photo: Wallpapers.directory }[type] ?? ""
        return { id: "", type: type, style: style, text: t, marks: "numbers", date: style === "analog" ? "bubble" : "none" }
    }
    // the tiles for this category (or the search)
    readonly property var tiles: {
        const q = query.trim().toLowerCase()
        const types = q ? Widgets.kinds.map(k => k.type) : category.types
        const out = []
        for (const t of types) {
            const k = Widgets.kind(t)
            if (!k) continue
            if (q && !(k.name.toLowerCase().includes(q) || k.styles.some(s => (styleNames[s] ?? s).toLowerCase().includes(q)))) continue
            for (const s of k.styles) out.push({ type: t, style: s, name: k.name, icon: k.icon, look: styleNames[s] ?? s, plugin: k.plugin ?? "" })
        }
        return out
    }

    visible: open || panel.x > -panel.width
    // Esc: drop the drag if there is one, else close the panel
    Keys.onEscapePressed: { if (drag.active) cancel(); else Ui.widgetGallery = false }

    // ── the panel ──
    Rectangle {
        id: panel
        width: Math.min(root.width * 0.48, 820)
        height: root.height - 32
        y: 16
        x: root.open ? 16 : -width - 30
        Behavior on x { NumberAnimation { duration: Theme.dur(root.open ? 520 : 300); easing.type: root.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: 0.9 } }
        radius: Theme.r(32)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        MouseArea { anchors.fill: parent }        // clicks here don't reach the desktop

        // categories
        Column {
            id: rail
            x: 14; y: 16
            width: 200
            spacing: 4
            Row {
                spacing: 10
                leftPadding: 6; bottomPadding: 10
                Rectangle {
                    width: 40; height: 40; radius: 20
                    color: Theme.primaryContainer
                    MaterialIcon { anchors.centerIn: parent; text: "widgets"; fill: 1; color: Theme.colOnPrimaryContainer }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "Add widgets"; font.pixelSize: 18; font.weight: Font.Bold }
                    StyledText { text: Widgets.kinds.length + " widgets"; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                }
            }
            Repeater {
                model: Widgets.categories
                Rectangle {
                    required property var modelData
                    readonly property bool on: root.cat === modelData.id && root.query === ""
                    width: rail.width; height: 48
                    radius: 24
                    color: on ? Theme.secondaryContainer : cm.containsMouse ? Theme.withAlpha(Theme.colOnSurface, Theme.hoverOpacity) : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.cat = modelData.id; search.text = ""; grid.contentY = 0 } }
                    Row {
                        x: 16; anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        MaterialIcon { text: modelData.icon; fill: parent.parent.on ? 1 : 0; color: parent.parent.on ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant }
                        StyledText { text: modelData.name; font.pixelSize: 14; font.weight: parent.parent.on ? Font.Bold : Font.Normal
                            color: parent.parent.on ? Theme.colOnSecondaryContainer : Theme.colOnSurface; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }
        }
        StyledText {
            anchors { left: rail.left; right: rail.right; bottom: parent.bottom; margins: 10; bottomMargin: 18 }
            wrapMode: Text.Wrap
            text: "Click to add, or hold and drag onto the desktop."
            font.pixelSize: 11; color: Theme.colOnSurfaceVariant
        }

        // header + tiles
        Item {
            id: right
            anchors { left: rail.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 14; rightMargin: 16; topMargin: 16; bottomMargin: 16 }
            Row {
                id: head
                width: parent.width
                spacing: 8
                StyledText {
                    width: parent.width - search.width - close.width - 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.query ? "Results" : root.category.name
                    font.pixelSize: 22; font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                TextBox { id: search; width: 180; implicitHeight: 40; placeholderText: "Search"; onTextChanged: root.query = text }
                IconButton { id: close; size: 40; icon: "close"; anchors.verticalCenter: parent.verticalCenter; onClicked: Ui.widgetGallery = false }
            }
            GridView {
                id: grid
                anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; topMargin: 14 }
                clip: true
                cellWidth: width / Math.max(2, Math.floor(width / 250))
                cellHeight: 220
                model: root.open ? root.tiles : []
                boundsBehavior: Flickable.StopAtBounds
                interactive: !drag.active
                delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        id: card
                        anchors { fill: parent; margins: 6 }
                        radius: Theme.r(22)
                        color: tm.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                        border.width: tm.containsMouse ? 2 : 1
                        border.color: tm.containsMouse ? Theme.primary : Theme.withAlpha(Theme.outlineVariant, 0.5)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: tm.pressed ? 0.97 : 1
                        Behavior on scale { NumberAnimation { duration: 150 } }

                        // the live preview, shrunk to fit
                        Item {
                            id: stage
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                            height: parent.height - 56
                            clip: true
                            Loader {
                                id: prev
                                readonly property real natW: item ? item.implicitWidth : 1
                                readonly property real natH: item ? item.implicitHeight : 1
                                readonly property real fit: Math.min(1, stage.width / Math.max(1, natW), stage.height / Math.max(1, natH))
                                width: natW; height: natH
                                scale: fit
                                transformOrigin: Item.Center
                                anchors.centerIn: parent
                                asynchronous: true
                                Component.onCompleted: {
                                    const m = tile.modelData
                                    if (m.plugin) setSource(Plugins.file(Plugins.find(m.plugin), "desktop"), { plugin: Plugins.api(m.plugin) })
                                    else setSource("faces/" + root.files[m.type] + ".qml")
                                }
                                onLoaded: {
                                    if (tile.modelData.plugin) return
                                    item.style = tile.modelData.style
                                    if (item.hasOwnProperty("widget")) item.widget = root.sample(tile.modelData.type, tile.modelData.style)
                                }
                            }
                            LoadingIndicator { anchors.centerIn: parent; visible: prev.status === Loader.Loading; width: 36; height: 36 }
                        }
                        Row {
                            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 14; bottomMargin: 12 }
                            spacing: 8
                            MaterialIcon { text: tile.modelData.icon; size: 18; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                StyledText { text: tile.modelData.name; font.pixelSize: 13; font.weight: Font.Bold }
                                StyledText { text: tile.modelData.look; font.pixelSize: 11; color: Theme.colOnSurfaceVariant }
                            }
                        }
                        IconButton {
                            anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                            size: 32; style: "tonal"; icon: "add"
                            opacity: tm.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            onClicked: root.addHere(tile.modelData, -1, -1)
                        }
                    }
                    // previews are only pictures here: this catches every press
                    MouseArea {
                        id: tm
                        anchors.fill: parent
                        anchors.bottomMargin: 50
                        hoverEnabled: true
                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        pressAndHoldInterval: 250
                        preventStealing: true          // scroll with the wheel; a drag here moves the widget
                        property point start
                        onPressed: m => start = Qt.point(m.x, m.y)
                        onPressAndHold: m => root.begin(tile, prev, m)
                        onPositionChanged: m => {
                            if (!drag.active && pressed && Math.hypot(m.x - start.x, m.y - start.y) > 10) root.begin(tile, prev, m)
                            if (drag.active) drag.follow(mapToItem(root, m.x, m.y))
                        }
                        onReleased: m => { if (drag.active) root.drop(mapToItem(root, m.x, m.y)) }
                        onCanceled: root.cancel()
                        onClicked: if (!drag.active && !drag.justDropped) root.addHere(tile.modelData, -1, -1)
                    }
                }
            }
            StyledText {
                anchors.centerIn: grid
                visible: root.tiles.length === 0
                text: "No widget called that"
                color: Theme.colOnSurfaceVariant
            }
        }
    }

    // ── dragging: the widget at its real size under your pointer ──
    QtObject {
        id: drag
        property bool active: false
        property bool justDropped: false
        property var tile: null
        property point grab            // where it was held, in the widget's own size
        property point at
        property int serial: 0         // which drag a late screenshot belongs to
        function follow(p) { at = p }
    }
    Image {
        id: ghost
        visible: drag.active
        x: drag.at.x - drag.grab.x
        y: drag.at.y - drag.grab.y
        z: 100
        opacity: 0.9
        smooth: true
        // smaller while over the panel, shrinking around the point you're
        // holding so it stays under the pointer
        property real s: overPanel ? 0.6 : 1
        Behavior on s { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        transform: Scale { origin.x: drag.grab.x; origin.y: drag.grab.y; xScale: ghost.s; yScale: ghost.s }
        readonly property bool overPanel: drag.at.x < panel.x + panel.width
    }
    // where it'll land
    Rectangle {
        visible: drag.active && !ghost.overPanel
        x: ghost.x - 6; y: ghost.y - 6
        width: ghost.width + 12; height: ghost.height + 12
        radius: Theme.radiusXL + 6
        color: Theme.withAlpha(Theme.primary, 0.08)
        border.width: 2
        border.color: Theme.primary
        z: 99
    }
    Timer { id: unblock; interval: 200; onTriggered: drag.justDropped = false }

    function begin(tile, prev, m) {
        if (drag.active || !prev.item) return
        const p = tile.mapToItem(prev, m.x, m.y)
        drag.grab = Qt.point(Math.max(0, Math.min(prev.natW, p.x)), Math.max(0, Math.min(prev.natH, p.y)))
        drag.tile = tile.modelData
        drag.at = tile.mapToItem(root, m.x, m.y)
        ghost.width = prev.natW; ghost.height = prev.natH
        drag.active = true
        const id = ++drag.serial
        prev.item.grabToImage(r => { if (drag.active && drag.serial === id) ghost.source = r.url }, Qt.size(prev.natW, prev.natH))
    }
    function cancel() { drag.active = false; ghost.source = "" }
    // a drag never outlives the panel, the category or the search it started in
    onOpenChanged: cancel()
    onCatChanged: cancel()
    onQueryChanged: cancel()

    // While dragging, this catches the pointer above everything. The tile that
    // started the drag can go away (the grid rebuilds, the press gets taken):
    // without this its release never arrives and the ghost would stay forever,
    // with the list stuck. Any move with no button held ends the drag.
    MouseArea {
        anchors.fill: parent
        z: 98
        enabled: drag.active
        visible: drag.active
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.ClosedHandCursor
        onPositionChanged: m => {
            if (!drag.active) return
            if (m.buttons === Qt.NoButton) root.drop(Qt.point(m.x, m.y))
            else drag.follow(Qt.point(m.x, m.y))
        }
        onPressed: m => root.drop(Qt.point(m.x, m.y))
        onReleased: m => root.drop(Qt.point(m.x, m.y))
        onWheel: w => root.cancel()
    }
    function drop(p) {
        if (!drag.active) return
        drag.active = false
        drag.justDropped = true; unblock.restart()
        ghost.source = ""
        if (p.x < panel.x + panel.width) return            // dropped back on the panel: nothing
        addHere(drag.tile, p.x - drag.grab.x, p.y - drag.grab.y)
    }
    // put it on the desktop; with no spot given, to the right of the panel
    function addHere(t, x, y) {
        const snap = v => Math.max(0, Math.round(v / 8) * 8)
        if (x < 0) { x = panel.x + panel.width + 40 + Math.round(Math.random() * 12) * 8; y = 80 + Math.round(Math.random() * 20) * 8 }
        Widgets.add(t.type, snap(x), snap(y), t.style)
        flash.text = t.name + " added"
        flash.opacity = 1; flashOff.restart()
    }
    Rectangle {
        id: flashBox
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - 120
        width: flash.implicitWidth + 32; height: 40; radius: 20
        color: Theme.inverseSurface
        opacity: flash.opacity
        z: 101
        StyledText { id: flash; anchors.centerIn: parent; opacity: 0; color: Theme.colInverseOnSurface; font.pixelSize: 13; font.weight: Font.DemiBold
            Behavior on opacity { NumberAnimation { duration: 250 } } }
    }
    Timer { id: flashOff; interval: 1600; onTriggered: flash.opacity = 0 }
}
