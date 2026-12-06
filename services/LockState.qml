pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pam

// Session lock state + password check through PAM (system/pam/password.conf only
// uses pam_unix, so failed attempts can't trip faillock and lock you out).
Singleton {
    id: root
    property bool locked: false
    readonly property bool busy: pam.active
    property string message: ""
    property string pending: ""
    signal failed()

    function lock() { message = ""; Ui.close(); locked = true }
    function tryUnlock(password) {
        if (pam.active || password === "") return
        pending = password
        message = ""
        pam.start()
    }

    PamContext {
        id: pam
        configDirectory: decodeURIComponent(Qt.resolvedUrl("../system/pam").toString().replace(/^file:\/\//, ""))
        config: "password.conf"
        onPamMessage: { if (responseRequired) respond(root.pending) }
        onCompleted: result => {
            root.pending = ""
            if (result === PamResult.Success) { root.message = ""; root.locked = false }
            else { root.message = "Wrong password"; root.failed() }
        }
        onError: err => {
            root.pending = ""
            root.message = "Couldn't check password"
            root.failed()
        }
    }
}
