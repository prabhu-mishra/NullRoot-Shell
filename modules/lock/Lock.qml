import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"

// ext-session-lock: the compositor blanks everything else until we unlock.
Scope {
    LockPreview {}
    WlSessionLock {
        locked: LockState.locked
        WlSessionLockSurface {
            color: "black"
            LockSurface {}
        }
    }
}
