import QtQuick
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"
import "../parts"
import Quickshell.Widgets

Page {
    id: page
    title: "Wallpaper"
    sub: "The picture behind everything. Your own go in Pictures/Wallpapers."

    // find: Random wallpaper | shuffle
    // find: Check wallpapers | broken repair
    Row {
        spacing: 8
        Chip { icon: "shuffle"; text: "Random"; filled: true; onClicked: Wallpapers.random() }
        Chip { icon: "view_carousel"; text: "Open the wallpaper dock"; onClicked: { Ui.settingsOpen = false; Ui.open("wallpaper") } }
        Chip { icon: "folder_open"; text: "Open folder"; onClicked: Quickshell.execDetached(["xdg-open", Wallpapers.directory]) }
        Chip { icon: "health_and_safety"; text: page.checking ? "Checking…" : "Check wallpapers"; enabled: !page.checking; onClicked: page.runCheck(false) }
    }

    // ── broken pictures (scripts/wallcheck.py) ──
    property bool checking: false
    property var report: null                  // { checked, found: [{file, problem, why, action}] }
    property bool fixed: false
    Component.onCompleted: if (Ui.wallCheck) { Ui.wallCheck = false; runCheck(false) }
    Connections { target: Ui; function onWallCheckChanged() { if (Ui.wallCheck) { Ui.wallCheck = false; page.runCheck(false) } } }
    function runCheck(fix) {
        checking = true
        fixed = fix
        checker.command = ["python3", "-I", Quickshell.shellDir + "/scripts/wallcheck.py", Wallpapers.directory, "--json"].concat(fix ? ["--fix"] : [])
        checker.running = true
    }
    Process {
        id: checker
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.report = JSON.parse(text) } catch (e) { page.report = { checked: 0, found: [], error: true } }
                page.checking = false
            }
        }
        onExited: code => { if (code !== 0) { page.checking = false; if (!page.report) page.report = { checked: 0, found: [], error: true } } }
    }
    readonly property var problems: report ? report.found : []
    function words(p) {
        return ({ broken: "Broken", damaged: "Damaged", junk: "Extra data", mislabelled: "Wrong extension" })[p] ?? p
    }
    function doing(p) {
        return ({ broken: "goes to the Trash", damaged: "goes to the Trash", junk: "trimmed, the original goes to the Trash", mislabelled: "renamed" })[p] ?? ""
    }

    Rectangle {
        visible: page.report !== null || page.checking
        width: parent.width
        height: reportCol.implicitHeight + 32
        radius: Theme.r(22)
        color: Theme.surfaceContainer
        Column {
            id: reportCol
            x: 18; y: 16
            width: parent.width - 36
            spacing: 10
            Row {
                spacing: 12
                Item {
                    width: 36; height: 36
                    LoadingIndicator { anchors.fill: parent; visible: page.checking; running: page.checking }
                    MaterialIcon {
                        anchors.centerIn: parent; visible: !page.checking; size: 28; fill: 1
                        text: page.report?.error ? "error" : page.problems.length === 0 || page.fixed ? "check_circle" : "report"
                        color: page.report?.error ? Theme.errorColor : page.problems.length === 0 || page.fixed ? Theme.primary : Theme.tertiary
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText {
                        font.pixelSize: 15; font.weight: Font.DemiBold
                        text: page.checking ? "Checking every picture…"
                            : page.report?.error ? "Couldn't check (needs ffmpeg and file)"
                            : page.problems.length === 0 ? "All good: nothing broken"
                            : page.fixed ? "Done: " + page.problems.length + " fixed"
                            : page.problems.length + (page.problems.length === 1 ? " picture needs" : " pictures need") + " attention"
                    }
                    StyledText {
                        visible: !page.checking && !!page.report && !page.report.error
                        font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                        text: (page.report?.checked ?? 0) + " pictures checked. Nothing is deleted for good: anything removed goes to the Trash."
                    }
                }
            }
            Repeater {
                model: page.checking ? [] : page.problems
                Rectangle {
                    required property var modelData
                    width: reportCol.width; height: 52; radius: Theme.r(16)
                    color: Theme.surfaceContainerHigh
                    Row {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter; size: 20
                            text: modelData.problem === "mislabelled" ? "edit" : modelData.problem === "junk" ? "content_cut" : "broken_image"
                            color: modelData.problem === "broken" || modelData.problem === "damaged" ? Theme.errorColor : Theme.primary
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            StyledText { text: modelData.file + "  ·  " + page.words(modelData.problem); font.pixelSize: 13; font.weight: Font.DemiBold; width: reportCol.width - 60; elide: Text.ElideMiddle }
                            StyledText {
                                text: page.fixed ? modelData.action : modelData.why + "  →  " + page.doing(modelData.problem)
                                font.pixelSize: 11; color: Theme.colOnSurfaceVariant; width: reportCol.width - 60; elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
            Row {
                visible: !page.checking && page.problems.length > 0 && !page.fixed
                spacing: 8
                Chip { icon: "auto_fix_high"; text: "Fix them"; filled: true; onClicked: page.runCheck(true) }
                Chip { icon: "close"; text: "Not now"; onClicked: page.report = null }
            }
            Chip {
                visible: !page.checking && (page.fixed || page.problems.length === 0) && !!page.report
                icon: "done"; text: "OK"; onClicked: { page.report = null; page.fixed = false }
            }
        }
    }

    Grid {
        id: grid
        width: parent.width
        columns: Math.max(2, Math.floor((width + 12) / 212))
        spacing: 12
        readonly property real cellW: (width - (columns - 1) * spacing) / columns
        Repeater {
            model: Wallpapers.model
            Item {
                id: cell
                required property string filePath
                required property string fileName
                readonly property bool cur: filePath === Wallpapers.current
                width: grid.cellW
                height: width * 9 / 16
                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: cell.cur ? 4 : 0
                    radius: cell.cur ? Theme.r(14) : Theme.r(18)
                    color: Theme.surfaceContainerHigh
                    Behavior on anchors.margins { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack } }
                    Image {
                        anchors.fill: parent
                        source: { Wallpapers.framesTick; return "file://" + Wallpapers.stillOf(cell.filePath) }
                        sourceSize.width: 320
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        scale: ma.containsMouse ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.r(18)
                    color: "transparent"
                    border.width: cell.cur ? 3 : 0
                    border.color: Theme.primary
                }
                Rectangle {
                    visible: cell.cur
                    anchors { right: parent.right; bottom: parent.bottom; margins: 10 }
                    width: 28; height: 28; radius: 14
                    color: Theme.primary
                    MaterialIcon { anchors.centerIn: parent; text: "check"; size: 18; fill: 1; color: Theme.colOnPrimary }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Wallpapers.set(cell.filePath) }
            }
        }
    }
    StyledText {
        visible: Wallpapers.model.count === 0
        text: "No pictures yet. Put some in " + Wallpapers.directory
        color: Theme.colOnSurfaceVariant
    }
}
