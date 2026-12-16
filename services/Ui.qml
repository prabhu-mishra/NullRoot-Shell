pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which overlay panel is open. Only one at a time: opening one closes the rest.
// The Settings window and widget edit mode live alongside the panels.
Singleton {
    // "", "launcher", "wallpaper", "cc", "notifs", "session", "overview", "clipboard"
    property string panel: ""
    function toggle(name) { panel = panel === name ? "" : name }
    function open(name) { panel = name }
    function close() { panel = "" }
    property string ccPage: "main"        // control centre page: main | wifi | bluetooth | sound | speedtest
    property bool ccEdit: false
    // the overview as a window switcher (Super+Tab): the first press opens it,
    // the next ones step through your windows, letting go picks (modules/overview/Overview.qml)
    property bool overviewSwitch: false
    property int overviewFirst: 1
    signal overviewStep(int dir)
    signal overviewPick()
    function switchWindows(dir) {
        if (panel === "overview") { overviewSwitch = true; overviewStep(dir) }
        else { overviewSwitch = true; overviewFirst = dir; panel = "overview" }
    }
    signal chargePeek(bool plugged)       // show the charging pop-up now (ipc call bar charging)
    property int barPopups: 0             // bar popups open right now (components/BarPopup.qml); the notch stays open for them
    property string pkgQuery: ""        // text for the Install / remove apps panel when it opens           // control centre quick-toggle edit mode
    property string pkgInfo: ""                 // packages panel: open on this package's details
    property string pkgTab: ""                  // packages panel: open on this tab (search | installed | appimages)
    property string pkgAppImage: ""             // packages panel: add this AppImage (file, link or GitHub page)

    // NullRoot Settings window
    property bool settingsOpen: false
    property string settingsPage: "home"
    function openSettings(page) {
        if (page) settingsPage = page
        if (settingsOpen) bringSettings()
        settingsOpen = true
        panel = ""
    }
    // Settings already open, maybe on another workspace: bring it here and focus it
    // (otherwise the gear seems to do nothing)
    function bringSettings() {
        const ws = Hyprland.focusedWorkspace?.name
        if (!ws) return
        const win = 'window = "title:^NullRoot Settings$"'
        Quickshell.execDetached(["sh", "-c", 'hyprctl dispatch "$1" >/dev/null && hyprctl dispatch "$2" >/dev/null', "sh",
            `hl.dsp.window.move({ workspace = "${ws}", ${win} })`, `hl.dsp.focus({ ${win} })`])
    }

    // Desktop widgets: drag / add / remove mode
    property bool widgetEdit: false
    property string galleryCat: ""
    property bool widgetGallery: false     // the add-widgets panel from the left (modules/widgets/Gallery.qml)
    property bool lockPreview: false       // modules/lock/LockPreview.qml
    property bool lockEdit: false          // in the preview: move, size and change the widgets
    property bool wallCheck: false          // Settings → Wallpaper runs scripts/wallcheck.py when it sees this
    signal notchSay(string icon, string title, string sub, bool warn)   // a short message in the notch or island
    signal notchTab(string tab)             // open the notch on a tab (home | claude)
    signal notchToggle()                   // open / close the notch or island on the focused screen

    // Restart the whole shell. The new one has to load before the old one
    // stops; if it doesn't, you keep this one and get a notification why.
    function reloadShell() {
        Quickshell.execDetached(["sh", "-c",
            'out=$(bash "$1/scripts/selfupdate.sh" restart 2>&1) || notify-send -u critical -a NullRoot -i dialog-error "The shell didn\'t reload" "$out"',
            "_", Quickshell.shellDir])
    }
    onWidgetEditChanged: if (!widgetEdit) widgetGallery = false
    onWidgetGalleryChanged: if (widgetGallery) widgetEdit = true
}
