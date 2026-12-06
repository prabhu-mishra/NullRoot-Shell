pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../config"

// Idle: lock, turn the screen off and sleep after the minutes set in
// Settings → Power & battery. Caffeine keeps everything awake. While music or a
// video plays (and "stay awake while media plays" is on) nothing happens.
Singleton {
    id: root
    property bool caffeine: false
    readonly property bool mediaPlaying: Config.o.idleMedia && Mpris.players.values.some(p => p.isPlaying)
    readonly property bool held: caffeine || mediaPlaying
    function toggleCaffeine() { caffeine = !caffeine }

    // screensaver (modules/screensaver/Screensaver.qml): shown while idle, gone on any input
    property bool saver: false
    function showSaver() { saver = true }
    IdleMonitor {
        id: saverIdle
        enabled: !root.held && Config.o.idleSaver > 0 && !LockState.locked
        timeout: Config.o.idleSaver * 60
        onIsIdleChanged: root.saver = isIdle
    }
    // a preview from Settings / IPC: any input ends it (shortly after it starts)
    IdleMonitor {
        enabled: root.saver && !saverIdle.isIdle
        timeout: 1
        respectInhibitors: false
        onIsIdleChanged: if (!isIdle) root.saver = false
    }
    Connections { target: LockState; function onLockedChanged() { if (LockState.locked) root.saver = false } }

    IdleMonitor {
        enabled: !root.held && Config.o.idleLock > 0
        timeout: Config.o.idleLock * 60
        onIsIdleChanged: if (isIdle) LockState.lock()
    }
    IdleMonitor {
        enabled: !root.held && Config.o.idleScreenOff > 0
        timeout: Config.o.idleScreenOff * 60
        onIsIdleChanged: Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "' + (isIdle ? "off" : "on") + '" })'])
    }
    IdleMonitor {
        enabled: !root.held && Config.o.idleSuspend > 0
        timeout: Config.o.idleSuspend * 60
        onIsIdleChanged: if (isIdle) { LockState.lock(); Quickshell.execDetached(["sh", "-c", "sleep 1; systemctl suspend"]) }
    }

    // Caffeine also tells apps and the compositor not to idle
    PanelWindow {
        id: awake
        visible: root.caffeine
        implicitWidth: 1; implicitHeight: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: true }
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "nullroot-caffeine"
        IdleInhibitor { window: awake; enabled: root.caffeine }
    }
}
