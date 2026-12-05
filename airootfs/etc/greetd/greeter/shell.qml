import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "file:///var/lib/materialos/greeter"

// MaterialOS greeter (greetd). Colors + wallpaper come from the last user's theme.
ShellRoot {
    id: root
    property string user: ""
    property string message: ""
    property bool busy: false
    property bool failed: false
    property bool leaving: false
    property var sessions: [["Hyprland", "Hyprland"]]

    FileView { id: lastUser; path: "/var/lib/materialos/last-user"; blockLoading: true }
    FileView { id: wallFile; path: "/var/lib/materialos/wallpaper"; blockLoading: true }
    Component.onCompleted: user = (lastUser.text() || "").trim()

    function login(password) {
        if (!user) return
        busy = true; failed = false; message = ""
        pending = password
        Greetd.createSession(user)
    }
    property string pending: ""

    Connections {
        target: Greetd
        function onAuthMessage(msg, error, responseRequired, echoResponse) {
            if (responseRequired) { Greetd.respond(root.pending); root.pending = "" }
            else if (error) root.message = msg
        }
        function onAuthFailure(msg) { root.busy = false; root.failed = true; root.message = msg || "Incorrect password"; Greetd.cancelSession() }
        function onError(err) { root.busy = false; root.failed = true; root.message = err }
        function onReadyToLaunch() { root.leaving = true; launchTimer.start() }
        function onLaunched() { Qt.quit() }
    }

    Timer { id: launchTimer; interval: 750; onTriggered: Greetd.launch(["materialos-hyprland"], [], true) }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            color: Colors.surface

            Image {
                id: wall
                anchors.fill: parent
                source: "file:///var/lib/materialos/wallpaper.jpg"
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: wall
                visible: wall.status === Image.Ready
                blurEnabled: true; blur: root.leaving ? 0 : 0.8; blurMax: 64
                Behavior on blur { NumberAnimation { duration: 700 } }
                scale: root.leaving ? 1.0 : 1.06
                Behavior on scale { NumberAnimation { duration: 750; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] } }
                brightness: -0.1
            }
            Rectangle { anchors.fill: parent; color: Qt.alpha(Colors.surface, 0.35) }

            SystemClock { id: clk; precision: SystemClock.Seconds }
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.14 }
                opacity: root.leaving ? 0 : 1
                transform: [Translate { y: root.leaving ? -220 : 0; Behavior on y { NumberAnimation { duration: 650; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] } } }]
                Behavior on opacity { NumberAnimation { duration: 500 } }
                spacing: 0
                // Big stacked clock, Pixel lock-screen style
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clk.date, "HH"); color: Colors.primary
                       font { family: "Roboto Flex"; pixelSize: 168; weight: Font.Medium } lineHeight: 0.8 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clk.date, "mm"); color: Colors.onSurface
                       font { family: "Roboto Flex"; pixelSize: 168; weight: Font.Light } lineHeight: 0.8 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 16; text: Qt.formatDateTime(clk.date, "dddd, d MMMM"); color: Colors.onSurface
                       font { family: "Roboto Flex"; pixelSize: 20 } }
            }

            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: parent.height * 0.14 }
                opacity: root.leaving ? 0 : 1
                transform: [Translate { y: root.leaving ? 180 : 0; Behavior on y { NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] } } }]
                Behavior on opacity { NumberAnimation { duration: 400 } }
                spacing: 14
                width: 360

                // avatar + user
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 72; height: 72; radius: 36; color: Colors.primaryContainer
                    Text { anchors.centerIn: parent; text: root.user ? root.user[0].toUpperCase() : "person"; color: Colors.onPrimaryContainer
                           font { family: root.user ? "Roboto Flex" : "Material Symbols Rounded"; pixelSize: 32; weight: Font.Medium } }
                }
                TextField {
                    id: userField
                    width: parent.width; height: 48
                    visible: !root.user || editing
                    property bool editing: false
                    horizontalAlignment: Text.AlignHCenter
                    text: root.user; placeholderText: "Username"
                    color: Colors.onSurface; placeholderTextColor: Colors.onSurfaceVariant
                    font { family: "Roboto Flex"; pixelSize: 16 }
                    background: Rectangle { radius: 24; color: Qt.alpha(Colors.surfaceContainerHigh, 0.85) }
                    onAccepted: { root.user = text.trim(); editing = false; pw.forceActiveFocus() }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !userField.visible
                    text: root.user; color: Colors.onSurface
                    font { family: "Roboto Flex"; pixelSize: 18; weight: Font.Medium }
                    MouseArea { anchors.fill: parent; onClicked: { userField.editing = true; userField.forceActiveFocus() } }
                }

                // Material pill password field with trailing arrow button
                Rectangle {
                    id: pwBox
                    width: root.leaving ? 56 : parent.width; height: 56; radius: 28
                    anchors.horizontalCenter: parent.horizontalCenter
                    Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] } }
                    color: Qt.alpha(Colors.surfaceContainerHigh, 0.9)
                    border.width: pw.activeFocus ? 2 : 0
                    border.color: root.failed ? Colors.error : Colors.primary
                    transform: Translate { id: shake }
                    SequentialAnimation {
                        id: shakeAnim
                        loops: 1
                        NumberAnimation { target: shake; property: "x"; to: -12; duration: 50 }
                        NumberAnimation { target: shake; property: "x"; to: 12; duration: 80 }
                        NumberAnimation { target: shake; property: "x"; to: -8; duration: 70 }
                        SpringAnimation { target: shake; property: "x"; to: 0; spring: 4; damping: 0.3 }
                    }
                    Connections { target: root; function onFailedChanged() { if (root.failed) { shakeAnim.start(); pw.text = "" } } }

                    TextField {
                        id: pw
                        anchors { left: parent.left; leftMargin: 24; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        placeholderText: "Password"
                        color: Colors.onSurface; placeholderTextColor: Colors.onSurfaceVariant
                        font { family: "Roboto Flex"; pixelSize: 16 }
                        background: null
                        enabled: !root.busy
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: root.login(text)
                    }
                    Rectangle {
                        id: go
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        width: 44; height: 44; radius: 22
                        color: Colors.primary
                        Text { anchors.centerIn: parent; text: root.leaving ? "check" : root.busy ? "progress_activity" : "arrow_forward"; color: Colors.onPrimary
                               font { family: "Material Symbols Rounded"; pixelSize: 24 }
                               RotationAnimation on rotation { running: root.busy && !root.leaving; from: 0; to: 360; duration: 1000; loops: Animation.Infinite } }
                        MouseArea { anchors.fill: parent; onClicked: root.login(pw.text) }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.message; visible: text !== ""
                    color: root.failed ? Colors.error : Colors.onSurfaceVariant
                    font { family: "Roboto Flex"; pixelSize: 13 }
                }
            }

            // power actions, bottom-right
            Row {
                anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
                spacing: 10
                Repeater {
                    model: [["restart_alt", "systemctl reboot"], ["power_settings_new", "systemctl poweroff"]]
                    Rectangle {
                        required property var modelData
                        width: 48; height: 48; radius: 24
                        color: Qt.alpha(Colors.surfaceContainerHigh, 0.85)
                        Text { anchors.centerIn: parent; text: parent.modelData[0]; color: Colors.onSurface; font { family: "Material Symbols Rounded"; pixelSize: 22 } }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["sh", "-c", parent.modelData[1]]) }
                    }
                }
            }
        }
    }
}
