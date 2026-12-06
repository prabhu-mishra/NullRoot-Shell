pragma Singleton
import QtQuick
import Quickshell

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
    property string pkgQuery: ""        // text for the Install / remove apps panel when it opens           // control centre quick-toggle edit mode

    // NullRoot Settings window
    property bool settingsOpen: false
    property string settingsPage: "appearance"
    function openSettings(page) {
        if (page) settingsPage = page
        settingsOpen = true
        panel = ""
    }

    // Desktop widgets: drag / add / remove mode
    property bool widgetEdit: false
    property string galleryCat: ""
    property bool widgetGallery: false
    signal notchToggle()                   // open / close the notch or island on the focused screen     // the add-widgets panel from the left (widgets/Gallery.qml)
    onWidgetEditChanged: if (!widgetEdit) widgetGallery = false
    onWidgetGalleryChanged: if (widgetGallery) widgetEdit = true
}
