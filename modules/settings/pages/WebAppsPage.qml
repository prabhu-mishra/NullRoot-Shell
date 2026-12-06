import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"

// Web apps: any website as its own app, with its own window and a launcher icon.
Page {
    id: page
    title: "Web apps"
    sub: "Turn a website into an app: its own window without tabs or address bar, its own icon in the launcher."

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../../../scripts/webapps.py").toString().replace(/^file:\/\//, ""))
    property var apps: []
    property var info: ({ browser: "", appMode: true })
    property string busyName: ""
    property string error: ""

    readonly property var suggestions: [
        { name: "WhatsApp", url: "https://web.whatsapp.com" }, { name: "ChatGPT", url: "https://chatgpt.com" },
        { name: "Claude", url: "https://claude.ai" }, { name: "YouTube", url: "https://youtube.com" },
        { name: "YouTube Music", url: "https://music.youtube.com" }, { name: "Gmail", url: "https://mail.google.com" },
        { name: "Google Calendar", url: "https://calendar.google.com" }, { name: "Notion", url: "https://notion.so" },
        { name: "GitHub", url: "https://github.com" }, { name: "Figma", url: "https://figma.com" },
        { name: "Discord", url: "https://discord.com/app" }, { name: "Instagram", url: "https://instagram.com" },
        { name: "X", url: "https://x.com" }, { name: "Telegram", url: "https://web.telegram.org" }
    ].filter(s => !apps.some(a => a.url.replace(/\/$/, "") === s.url))

    function reload() { lister.running = true }
    function add(name, url) {
        if (!name.trim() || !url.trim() || adder.running) return
        error = ""; busyName = name.trim()
        adder.command = ["python3", "-I", script, "add", name.trim(), url.trim()]
        adder.running = true
    }
    Component.onCompleted: { reload(); browserProc.running = true }

    Process { id: lister; command: ["python3", "-I", page.script, "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.apps = JSON.parse(text) } catch (e) {} } } }
    Process { id: browserProc; command: ["python3", "-I", page.script, "browser"]
        stdout: StdioCollector { onStreamFinished: { try { page.info = JSON.parse(text) } catch (e) {} } } }
    Process {
        id: adder
        stderr: StdioCollector { onStreamFinished: if (text.trim()) page.error = text.trim().split("\n").pop() }
        onExited: code => { page.busyName = ""; if (code === 0) { nameBox.text = ""; urlBox.text = "" } page.reload() }
    }
    Process { id: remover; onExited: page.reload() }

    SettingGroup {
        title: "New web app"
        SettingRow {
            icon: "add_link"
            title: "Name and address"
            sub: page.info.browser ? ("Opens in " + page.info.browser + (page.info.appMode ? " as an app window." : " (a normal window: install a Chromium-based browser for app windows).")) : ""
            wide: true
            Column {
                width: parent.width
                spacing: 10
                Row {
                    width: parent.width
                    spacing: 10
                    TextBox { id: nameBox; width: 200; placeholderText: "Name, like WhatsApp"; onAccepted: urlBox.forceActiveFocus() }
                    TextBox { id: urlBox; width: parent.width - 200 - addBtn.width - 20; placeholderText: "web.whatsapp.com"; onAccepted: page.add(nameBox.text, urlBox.text) }
                    Chip {
                        id: addBtn
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "add"; text: "Create"; filled: true
                        onClicked: page.add(nameBox.text, urlBox.text)
                    }
                }
                Row {
                    visible: page.busyName !== "" || page.error !== ""
                    spacing: 10
                    WavyCircle { visible: page.busyName !== ""; width: 22; height: 22; indeterminate: true; thickness: 3; amplitude: 0.8 }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: page.busyName ? "Making " + page.busyName + " and fetching its icon…" : "Couldn't make it: " + page.error
                        color: page.busyName ? Theme.colOnSurfaceVariant : Theme.errorColor
                        font.pixelSize: 13
                    }
                }
            }
        }
        SettingRow {
            visible: page.suggestions.length > 0
            icon: "auto_awesome"
            title: "Quick add"
            sub: "One click makes the app."
            wide: true
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: page.suggestions
                    Chip {
                        required property var modelData
                        icon: "add"; text: modelData.name
                        onClicked: page.add(modelData.name, modelData.url)
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "Your web apps"
        StyledText {
            visible: page.apps.length === 0
            x: 16
            text: "None yet. Make one above and it shows up in the launcher (Super + A)."
            color: Theme.colOnSurfaceVariant
            font.pixelSize: 13
            bottomPadding: 10
        }
        Repeater {
            model: page.apps
            Rectangle {
                id: row
                required property var modelData
                width: parent.width; height: 64
                radius: Theme.r(20)
                color: hov.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true }
                Rectangle {
                    id: ic
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 40; radius: 12
                    color: Theme.surfaceContainerHighest
                    Image {
                        id: img
                        anchors.centerIn: parent
                        width: 28; height: 28
                        sourceSize: Qt.size(56, 56)
                        fillMode: Image.PreserveAspectFit
                        source: row.modelData.icon.startsWith("/") ? "file://" + row.modelData.icon : Quickshell.iconPath(row.modelData.icon, true)
                    }
                    MaterialIcon { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: "public"; color: Theme.colOnSurfaceVariant }
                }
                Column {
                    anchors { left: ic.right; leftMargin: 14; right: btns.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    StyledText { text: row.modelData.name; font.pixelSize: 15; font.weight: Font.DemiBold }
                    StyledText { width: parent.width; text: row.modelData.url; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                }
                Row {
                    id: btns
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Chip { icon: "open_in_new"; text: "Open"; onClicked: Quickshell.execDetached(["gtk-launch", "nullroot-webapp-" + row.modelData.id]) }
                    IconButton {
                        size: 36; icon: "delete"
                        onClicked: { remover.command = ["python3", "-I", page.script, "remove", row.modelData.id]; remover.running = true }
                    }
                }
            }
        }
    }
}
