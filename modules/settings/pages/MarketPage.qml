import QtQuick
import Quickshell
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Settings → Marketplace (services/Market.qml, scripts/market.py)
Page {
    id: page
    title: "Marketplace"
    sub: "Themes, wallpapers, plugins and widgets to add to your shell. NullRoot ships small; take only what you like. Everything you install can be removed again."

    Component.onCompleted: if (!Market.loaded) Market.refresh()
    property string kind: "all"
    property string query: ""
    readonly property var shown: Market.items.filter(i =>
        (kind === "all" || i.kind === kind || (kind === "installed" && i.installed))
        && (!query || (i.name + " " + (i.description ?? "") + " " + (i.author ?? "") + " " + (i.tags ?? []).join(" ")).toLowerCase().includes(query.toLowerCase())))
    readonly property var kindName: ({ theme: "Theme", wallpaper: "Wallpaper", plugin: "Plugin", widget: "Widget" })
    readonly property var kindIcon: ({ theme: "palette", wallpaper: "wallpaper", plugin: "extension", widget: "widgets" })

    // ── filter and search ──
    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: [{ k: "all", t: "All" }, { k: "theme", t: "Themes" }, { k: "wallpaper", t: "Wallpapers" },
                    { k: "plugin", t: "Plugins" }, { k: "widget", t: "Widgets" }, { k: "installed", t: "Installed" }]
            Chip {
                required property var modelData
                text: modelData.t
                selected: page.kind === modelData.k
                onClicked: page.kind = modelData.k
            }
        }
        Chip {
            icon: "refresh"; text: Market.loading ? "Loading…" : "Refresh"
            onClicked: Market.refresh()
        }
    }
    TextBox {
        width: parent.width
        placeholderText: "Search the marketplace…"
        onTextChanged: page.query = text
    }

    // what just happened / what's wrong
    Rectangle {
        visible: !!(Market.message || Market.error || Market.note)
        width: parent.width
        height: msg.implicitHeight + 24
        radius: Theme.r(16)
        color: Market.error ? Theme.errorContainer : Theme.secondaryContainer
        Row {
            x: 14; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: Market.error ? "error" : Market.busy ? "downloading" : "info"
                color: Market.error ? Theme.colOnErrorContainer : Theme.colOnSecondaryContainer
            }
            StyledText {
                id: msg
                anchors.verticalCenter: parent.verticalCenter
                width: page.width - 120
                wrapMode: Text.WordWrap
                text: Market.error || Market.message || Market.note
                font.pixelSize: 13
                color: Market.error ? Theme.colOnErrorContainer : Theme.colOnSecondaryContainer
            }
        }
    }

    Item {
        width: parent.width; height: 60
        visible: Market.loading && !Market.loaded
        LoadingIndicator { anchors.centerIn: parent; width: 40; height: 40 }
    }
    StyledText {
        visible: Market.loaded && page.shown.length === 0
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        topPadding: 20; bottomPadding: 20
        text: page.kind === "installed" ? "Nothing from the marketplace yet." : "Nothing here matches."
        color: Theme.colOnSurfaceVariant
    }

    // ── the items ──
    Grid {
        id: grid
        width: parent.width
        columns: Math.max(1, Math.floor((width + 12) / 300))
        spacing: 12
        readonly property real cellW: (width - (columns - 1) * spacing) / columns
        Repeater {
            model: page.shown
            Rectangle {
                id: card
                required property var modelData
                readonly property var it: modelData
                readonly property bool code: it.kind === "plugin" || it.kind === "widget"
                readonly property bool working: Market.busy === it.id
                property bool asking: false              // a plugin: "it runs code" shown, waiting for a second click
                width: grid.cellW
                height: col.implicitHeight + 16
                radius: Theme.r(24)
                color: Theme.surfaceContainer
                clip: true

                Column {
                    id: col
                    x: 8; y: 8
                    width: parent.width - 16
                    spacing: 8
                    // preview
                    Rectangle {
                        width: parent.width; height: width * 0.5
                        radius: Theme.r(18)
                        color: Theme.surfaceContainerHigh
                        clip: true
                        Image {
                            id: pic
                            anchors.fill: parent
                            source: card.it.preview ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 600
                        }
                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: pic.status !== Image.Ready
                            text: page.kindIcon[card.it.kind] ?? "extension"
                            size: 36; color: Theme.colOnSurfaceVariant
                        }
                        Rectangle {
                            anchors { left: parent.left; top: parent.top; margins: 8 }
                            height: 24; radius: 12; width: kl.implicitWidth + 18
                            color: Theme.withAlpha(Theme.surface, 0.85)
                            StyledText { id: kl; anchors.centerIn: parent; text: page.kindName[card.it.kind] ?? ""; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        Rectangle {
                            visible: card.it.installed
                            anchors { right: parent.right; top: parent.top; margins: 8 }
                            height: 24; radius: 12; width: il.implicitWidth + 18
                            color: card.it.update ? Theme.tertiary : Theme.primary
                            StyledText { id: il; anchors.centerIn: parent; text: card.it.update ? "Update" : "Installed"; font.pixelSize: 11; font.weight: Font.Bold
                                color: card.it.update ? Theme.colOnTertiary : Theme.colOnPrimary }
                        }
                    }
                    Column {
                        x: 6; width: parent.width - 12
                        spacing: 2
                        StyledText { width: parent.width; text: card.it.name; font.pixelSize: 15; font.weight: Font.Bold; elide: Text.ElideRight }
                        StyledText {
                            width: parent.width; elide: Text.ElideRight
                            text: [card.it.author ? "by " + card.it.author : "", card.it.version ? "v" + card.it.version : "", card.it.license ?? ""].filter(s => s).join("  ·  ")
                            font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                        }
                        StyledText {
                            width: parent.width; topPadding: 4
                            text: card.it.description ?? ""
                            wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                            font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                        }
                        StyledText {
                            visible: card.asking
                            width: parent.width; topPadding: 6
                            text: "A " + (card.it.kind === "widget" ? "widget" : "plugin") + " runs code on your computer, with your permissions. Only install ones you trust. Click again to install."
                            wrapMode: Text.WordWrap
                            font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.errorColor
                        }
                    }
                    Row {
                        x: 4
                        spacing: 6
                        Chip {
                            visible: !card.it.installed || card.it.update
                            enabled: !Market.busy
                            filled: true
                            icon: card.working ? "hourglass_top" : card.it.update ? "upgrade" : "download"
                            text: card.working ? "Working…" : card.asking ? "Install anyway"
                                : card.it.update ? "Update to " + card.it.version : "Install"
                            onClicked: {
                                if (card.code && !card.it.installed && !card.asking) { card.asking = true; return }
                                card.asking = false
                                Market.install(card.it)
                            }
                        }
                        Chip {
                            visible: card.it.installed
                            enabled: !Market.busy
                            icon: "delete"; text: "Remove"
                            onClicked: Market.remove(card.it)
                        }
                        Chip {
                            visible: card.it.installed && card.code
                            icon: "extension"; text: "Plugins"
                            onClicked: Ui.openSettings("plugins")
                        }
                        Chip {
                            visible: card.it.installed && card.it.kind === "theme"
                            icon: "palette"; text: "Use it"
                            onClicked: Themes.apply("user:" + card.it.id)
                        }
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Share your own"
        SettingRow {
            icon: "upload"
            title: "Add something to the marketplace"
            sub: "Themes, wallpapers you made, plugins and widgets: open a pull request on the NullRoot-Marketplace repo. Every plugin is read before it goes in."
            Chip {
                icon: "open_in_new"; text: "How to"
                onClicked: Qt.openUrlExternally("https://github.com/prabhu-mishra/NullRoot-Marketplace#add-yours")
            }
        }
    }
}
