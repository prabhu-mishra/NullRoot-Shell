import QtQuick
import QtQuick.Effects

// NullRoot-Shell login screen for SDDM (Qt 6). It looks like the NullRoot lock
// screen: blurred wallpaper, a big two-tone clock, the password in a Material 3
// pill with a shape per character, sleep / restart / power off. Colours,
// wallpaper and options come from theme.conf.user, which NullRoot writes
// (Settings → Lock screen → Login screen).
//
// SDDM gives us: sddm (login, power), userModel, sessionModel, config, keyboard.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: c("surface", "#1a120d")

    // ── settings ──
    function cfg(k, d) {
        let v
        try { v = typeof config.stringValue === "function" ? config.stringValue(k) : config[k] } catch (e) {}
        return v === undefined || v === null || v === "" ? d : String(v)
    }
    function c(k, d) { return cfg(k, d) }
    // Qt gives 24-hour hours unless AM/PM is in the same format, so do it here
    function hours(d) { const h = d.getHours(); return root.h24 ? (h < 10 ? "0" + h : String(h)) : String((h + 11) % 12 + 1) }
    function on(k, d) { const v = cfg(k, d ? "true" : "false"); return v === "true" || v === "1" }
    readonly property string font: cfg("font", "Roboto")
    readonly property string iconFont: cfg("iconFont", "Material Symbols Rounded")
    readonly property real blurAmount: Math.max(0, Math.min(1, Number(cfg("blur", "0.7"))))
    readonly property real dim: Math.max(0, Math.min(0.9, Number(cfg("dim", "0.35"))))
    readonly property bool h24: on("clock24h", true)

    // ── who and what ──
    property int userIndex: 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string userName: ""
    property string realName: ""
    property bool busy: false
    property string message: ""
    readonly property var shapes: [0.5, 0.18, 0.3, 0.5, 0.08, 0.38, 0.5, 0.24]

    Component.onCompleted: {
        // start on whoever logged in last
        for (let i = 0; i < userModel.count; i++)
            if (userModel.data(userModel.index(i, 0), 257) === userModel.lastUser) userIndex = i
        pickUser(userIndex)
        field.forceActiveFocus()
        intro.start()
    }
    // Qt.UserRole + 1 = name, + 2 = realName (SDDM's UserModel roles)
    function pickUser(i) {
        userIndex = i
        userName = userModel.data(userModel.index(i, 0), 257) ?? ""
        realName = userModel.data(userModel.index(i, 0), 258) ?? ""
        field.text = ""
        message = ""
    }
    function sessionName(i) { return sessionModel.data(sessionModel.index(i, 0), 260) || sessionModel.data(sessionModel.index(i, 0), 258) || "Session" }
    function login() {
        if (busy || !userName) return
        busy = true
        message = ""
        sddm.login(userName, field.text, sessionIndex)
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.message = "That password didn't work"
            field.text = ""
            shake.restart()
            field.forceActiveFocus()
        }
        function onLoginSucceeded() { root.message = "" }
    }

    property real t: 0
    NumberAnimation on t { id: intro; running: false; to: 1; duration: 900; easing.type: Easing.OutBack; easing.overshoot: 1.2 }

    // ── background ──
    Image {
        id: wall
        anchors.fill: parent
        source: root.cfg("background", "background.jpg")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        visible: wall.status === Image.Ready
        blurEnabled: root.blurAmount > 0
        blur: root.blurAmount
        blurMax: 64
        saturation: -0.2 * root.blurAmount
        autoPaddingEnabled: false
    }
    Rectangle { anchors.fill: parent; color: root.c("surface", "#1a120d"); opacity: root.dim }

    // ── top ──
    Text {
        anchors { top: parent.top; left: parent.left; margins: 30 }
        visible: root.on("greeting", true)
        opacity: Math.min(1, root.t)
        text: {
            const h = clock.now.getHours()
            return (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening") + (root.realName || root.userName ? ", " + (root.realName || root.userName).split(" ")[0] : "")
        }
        font.family: root.font; font.pixelSize: 18; font.weight: Font.Medium
        color: root.c("onSurface", "#f0dfd7")
    }
    Text {
        anchors { top: parent.top; right: parent.right; margins: 30 }
        opacity: Math.min(1, root.t) * 0.8
        text: sddm.hostName ?? ""
        font.family: root.font; font.pixelSize: 15
        color: root.c("onSurfaceVariant", "#d7c2b8")
    }

    // ── clock ──
    Item {
        id: clock
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
    }
    Column {
        id: clockCol
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.12 + (1 - root.t) * 60
        opacity: Math.min(1, root.t)
        scale: 0.9 + 0.1 * root.t
        spacing: root.cfg("clock", "stacked") === "stacked" ? -root.height * 0.04 : 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.cfg("clock", "stacked") === "stacked"
            text: root.hours(clock.now)
            font.family: root.font; font.pixelSize: root.height * 0.14; font.weight: Font.Black
            color: root.c("primary", "#ffb68b")
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.cfg("clock", "stacked") === "stacked"
            text: Qt.formatTime(clock.now, "mm")
            font.family: root.font; font.pixelSize: root.height * 0.14; font.weight: Font.Black
            color: root.c("tertiary", "#c8ca94")
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.cfg("clock", "stacked") !== "stacked"
            Text {
                text: root.hours(clock.now)
                font.family: root.font; font.pixelSize: root.height * 0.12; font.weight: Font.Black
                color: root.c("primary", "#ffb68b")
            }
            Text {
                text: ":" + Qt.formatTime(clock.now, "mm")
                font.family: root.font; font.pixelSize: root.height * 0.12; font.weight: Font.Black
                color: root.c("tertiary", "#c8ca94")
            }
            Text {
                visible: !root.h24
                anchors.baseline: parent.children[0].baseline
                text: " " + Qt.formatTime(clock.now, "AP")
                font.family: root.font; font.pixelSize: root.height * 0.035; font.weight: Font.Bold
                color: root.c("onSurfaceVariant", "#d7c2b8")
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.on("seconds", false)
            text: Qt.formatTime(clock.now, "ss")
            font.family: root.font; font.pixelSize: root.height * 0.03; font.weight: Font.Bold
            color: root.c("onSurfaceVariant", "#d7c2b8")
        }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: clockCol.bottom; topMargin: 10 }
        opacity: Math.min(1, root.t)
        text: Qt.formatDate(clock.now, "dddd, d MMMM")
        font.family: root.font; font.pixelSize: 21; font.weight: Font.Medium
        color: root.c("onSurface", "#f0dfd7")
    }

    // ── who: other users, if there are more ──
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: pill.top; anchors.bottomMargin: 22
        visible: userModel.count > 1
        spacing: 10
        opacity: Math.min(1, root.t)
        Repeater {
            model: userModel
            Rectangle {
                required property int index
                required property string name
                required property string realName
                readonly property bool cur: index === root.userIndex
                width: label.implicitWidth + 44; height: 36; radius: 18
                color: cur ? root.c("primaryContainer", "#6f3812") : root.c("surfaceHigh", "#2a201a")
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Rectangle {
                        width: 22; height: 22; radius: 11
                        color: root.c("primary", "#ffb68b")
                        Text { anchors.centerIn: parent; text: (realName || name).charAt(0).toUpperCase(); font.family: root.font; font.pixelSize: 11; font.weight: Font.Bold; color: root.c("onPrimary", "#522300") }
                    }
                    Text {
                        id: label
                        anchors.verticalCenter: parent.verticalCenter
                        text: realName || name
                        font.family: root.font; font.pixelSize: 13
                        color: cur ? root.c("onPrimaryContainer", "#ffdbc8") : root.c("onSurface", "#f0dfd7")
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.pickUser(index); field.forceActiveFocus() } }
            }
        }
    }

    // ── password pill ──
    Item {
        id: pill
        width: Math.min(400, root.width - 60)
        height: 58
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.76 + (1 - root.t) * 80
        opacity: Math.min(1, root.t)
        property real dx: 0
        SequentialAnimation {
            id: shake
            NumberAnimation { target: pill; property: "dx"; to: -18; duration: 50 }
            NumberAnimation { target: pill; property: "dx"; to: 16; duration: 70 }
            NumberAnimation { target: pill; property: "dx"; to: -10; duration: 70 }
            NumberAnimation { target: pill; property: "dx"; to: 6; duration: 70 }
            NumberAnimation { target: pill; property: "dx"; to: 0; duration: 220; easing.type: Easing.OutBack }
        }
        Rectangle {
            x: pill.dx
            width: parent.width; height: parent.height
            radius: height / 2
            color: root.c("surfaceHigh", "#2a201a")
            border.width: root.message ? 2 : field.activeFocus ? 0 : 0
            border.color: root.c("error", "#ffb4ab")

            Rectangle {
                id: avatar
                anchors { left: parent.left; leftMargin: 9; verticalCenter: parent.verticalCenter }
                width: 40; height: 40; radius: 20
                color: root.c("primaryContainer", "#6f3812")
                Text {
                    anchors.centerIn: parent
                    text: (root.realName || root.userName || "?").charAt(0).toUpperCase()
                    font.family: root.font; font.pixelSize: 18; font.weight: Font.Bold
                    color: root.c("onPrimaryContainer", "#ffdbc8")
                }
            }
            TextInput {
                id: field
                anchors { left: avatar.right; leftMargin: 14; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                echoMode: TextInput.Password
                color: "transparent"
                selectionColor: "transparent"
                selectedTextColor: "transparent"
                cursorVisible: false
                font.family: root.font; font.pixelSize: 16
                clip: true
                focus: true
                enabled: !root.busy
                onAccepted: root.login()
                Keys.onEscapePressed: text = ""
                onTextChanged: if (text) root.message = ""

                // one shape per character, popping in
                Item {
                    anchors.fill: parent
                    clip: true
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.min(0, parent.width - width)
                        spacing: 6
                        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Repeater {
                            model: field.text.length
                            Rectangle {
                                required property int index
                                width: 16; height: 16
                                radius: width * root.shapes[index % root.shapes.length]
                                rotation: index % 4 === 1 ? 45 : 0
                                color: root.busy ? root.c("outline", "#a08d84") : index % 3 === 1 ? root.c("tertiary", "#c8ca94") : root.c("primary", "#ffb68b")
                                scale: 0
                                Component.onCompleted: scale = 1
                                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
                            }
                        }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !field.text
                    text: root.busy ? "Logging in…" : "Password"
                    font.family: root.font; font.pixelSize: 15
                    color: root.c("onSurfaceVariant", "#d7c2b8")
                }
            }
            Rectangle {
                id: go
                anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
                width: 40; height: 40; radius: 20
                color: goArea.pressed ? Qt.darker(root.c("primary", "#ffb68b"), 1.15) : root.c("primary", "#ffb68b")
                Text {
                    anchors.centerIn: parent
                    text: root.busy ? "progress_activity" : "arrow_forward"
                    font.family: root.iconFont; font.pixelSize: 22
                    color: root.c("onPrimary", "#522300")
                    RotationAnimation on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                }
                MouseArea { id: goArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
            }
        }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: pill.bottom; topMargin: 14 }
        opacity: Math.min(1, root.t)
        text: root.message ? root.message : keyboard.capsLock ? "Caps Lock is on" : (root.userName ? root.userName : "")
        font.family: root.font; font.pixelSize: 14
        color: root.message || keyboard.capsLock ? root.c("error", "#ffb4ab") : root.c("onSurfaceVariant", "#d7c2b8")
    }

    // ── bottom left: session ──
    Rectangle {
        anchors { left: parent.left; bottom: parent.bottom; margins: 26 }
        visible: sessionModel.count > 0
        width: sessRow.implicitWidth + 28; height: 44; radius: 22
        color: sessArea.containsMouse ? root.c("surfaceHighest", "#352a24") : root.c("surfaceHigh", "#2a201a")
        opacity: Math.min(1, root.t)
        Row {
            id: sessRow
            anchors.centerIn: parent
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: "desktop_windows"; font.family: root.iconFont; font.pixelSize: 20; color: root.c("primary", "#ffb68b") }
            Text { anchors.verticalCenter: parent.verticalCenter; text: root.sessionName(root.sessionIndex); font.family: root.font; font.pixelSize: 14; color: root.c("onSurface", "#f0dfd7") }
            Text { anchors.verticalCenter: parent.verticalCenter; visible: sessionModel.count > 1; text: "unfold_more"; font.family: root.iconFont; font.pixelSize: 18; color: root.c("onSurfaceVariant", "#d7c2b8") }
        }
        MouseArea {
            id: sessArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.sessionIndex = (root.sessionIndex + 1) % sessionModel.count; field.forceActiveFocus() }
        }
    }

    // ── bottom right: power ──
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 26 }
        visible: root.on("power", true)
        spacing: 10
        opacity: Math.min(1, root.t)
        Repeater {
            model: [
                { icon: "bedtime", ok: sddm.canSuspend, act: "suspend" },
                { icon: "restart_alt", ok: sddm.canReboot, act: "reboot" },
                { icon: "power_settings_new", ok: sddm.canPowerOff, act: "powerOff" }
            ]
            Rectangle {
                required property var modelData
                visible: modelData.ok
                width: 44; height: 44; radius: pArea.containsMouse ? 14 : 22
                Behavior on radius { NumberAnimation { duration: 180 } }
                color: pArea.containsMouse ? root.c("primaryContainer", "#6f3812") : root.c("surfaceHigh", "#2a201a")
                Text {
                    anchors.centerIn: parent
                    text: modelData.icon
                    font.family: root.iconFont; font.pixelSize: 22
                    color: pArea.containsMouse ? root.c("onPrimaryContainer", "#ffdbc8") : root.c("onSurface", "#f0dfd7")
                }
                MouseArea {
                    id: pArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sddm[modelData.act]()
                }
            }
        }
    }

    // any click gives the field its focus back
    MouseArea { anchors.fill: parent; z: -1; onClicked: field.forceActiveFocus() }
}
