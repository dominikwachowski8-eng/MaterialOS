import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"

// MaterialOS Assistant: a side sheet (Super+A) that chats through materialos-ai (Google Gemini or a local model)
PanelWindow {
    id: win
    property bool open: false
    property bool busy: false
    property string status: ""

    WlrLayershell.namespace: "materialos-assistant"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; right: true }
    margins { top: 52; bottom: 12; right: 12 }
    implicitWidth: 440
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || slide.running

    function toggle() { open = !open; if (open) { input.forceActiveFocus(); statusProc.running = true } }
    function ask(text) {
        text = text.trim()
        if (!text || busy) return
        msgs.append({ role: "user", text: text, err: false })
        msgs.append({ role: "assistant", text: "", err: false })
        input.text = ""
        busy = true
        chat.command = ["materialos-ai", text]
        chat.running = true
    }

    IpcHandler {
        target: "assistant"
        function toggle(): void { win.toggle() }
        function ask(text: string): void { if (!win.open) win.toggle(); win.ask(text) }
    }

    ListModel { id: msgs }

    Process {
        id: chat
        stdout: SplitParser {
            onRead: line => {
                let d; try { d = JSON.parse(line) } catch (e) { return }
                const i = msgs.count - 1
                if (d.t) msgs.setProperty(i, "text", msgs.get(i).text + d.t)
                if (d.error) { msgs.setProperty(i, "text", d.error); msgs.setProperty(i, "err", true) }
                list.positionViewAtEnd()
            }
        }
        onExited: win.busy = false
    }
    Process {
        id: statusProc
        command: ["materialos-ai", "--status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text)
                    win.status = !s.ready ? "Add a Google AI key in Settings → Assistant"
                               : (s.provider === "gemini" ? "Google Gemini · " : "On this computer · ") + s.model
                } catch (e) { win.status = "" }
            }
        }
    }
    Process { id: reset; command: ["materialos-ai", "--reset"] }

    // glowing gradient ring: slow when idle, fast and brighter while thinking
    Item {
        anchors.fill: sheet; anchors.margins: -2
        opacity: sheet.opacity * (win.busy ? 0.95 : 0.5)
        Behavior on opacity { NumberAnimation { duration: Motion.long } }
        clip: true
        Rectangle {
            width: parent.width * 2.4; height: width; anchors.centerIn: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Colors.primary }
                GradientStop { position: 0.35; color: Colors.tertiary }
                GradientStop { position: 0.7; color: Colors.secondary }
                GradientStop { position: 1.0; color: Colors.primary }
            }
            RotationAnimation on rotation { loops: Animation.Infinite; from: 0; to: 360; duration: win.busy ? 2500 : 9000 }
        }
    }

    Rectangle {
        id: sheet
        width: parent.width; height: parent.height
        radius: 28
        color: Glass.panel(Colors.surfaceContainer)
        border.width: 1
        border.color: Glass.enabled ? Glass.edge : Qt.alpha(Colors.outline, 0.15)
        x: win.open ? 0 : width + 24
        opacity: win.open ? 1 : 0
        Behavior on x {
            NumberAnimation {
                id: slide
                duration: win.open ? Motion.long : Motion.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: win.open ? Motion.emphasizedDecel : Motion.emphasizedAccel
            }
        }
        Behavior on opacity { NumberAnimation { duration: Motion.medium } }

        // header
        Row {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
            spacing: 12
            Rectangle {
                id: orb
                width: 44; height: 44; radius: 22
                gradient: Gradient {
                    GradientStop { position: 0; color: Colors.primary }
                    GradientStop { position: 0.55; color: Colors.tertiary }
                    GradientStop { position: 1; color: Colors.secondary }
                }
                SequentialAnimation on scale {
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.08; duration: win.busy ? 500 : 2000; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: win.busy ? 500 : 2000; easing.type: Easing.InOutSine }
                }
                Text { anchors.centerIn: parent; text: "auto_awesome"; font.family: "Material Symbols Rounded"; font.pixelSize: 24; color: "white"
                       RotationAnimation on rotation { running: win.busy; loops: Animation.Infinite; from: 0; to: 360; duration: 1200 } }
            }
            Column {
                width: parent.width - 44 - 40 - 24
                anchors.verticalCenter: parent.verticalCenter
                Text { text: "Assistant"; font.pixelSize: 18; font.weight: Font.DemiBold; color: Colors.onSurface }
                Text { text: win.status; font.pixelSize: 12; color: Colors.onSurfaceVariant; elide: Text.ElideRight; width: parent.width }
            }
            Rectangle {
                width: 40; height: 40; radius: 20
                color: newMa.containsMouse ? Colors.surfaceContainerHigh : "transparent"
                Text { anchors.centerIn: parent; text: "add_comment"; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: Colors.onSurfaceVariant }
                MouseArea { id: newMa; anchors.fill: parent; hoverEnabled: true; onClicked: { msgs.clear(); reset.running = true } }
            }
        }

        // empty state: gradient greeting and colourful suggestion cards
        Column {
            visible: msgs.count === 0
            anchors { left: parent.left; right: parent.right; bottom: composer.top; margins: 20 }
            spacing: 14
            Text {
                text: "Hi " + (Quickshell.env("USER") ? Quickshell.env("USER").charAt(0).toUpperCase() + Quickshell.env("USER").slice(1) : "there")
                font.pixelSize: 34; font.weight: Font.DemiBold
                // colour drifts through the palette like the preview's gradient text
                SequentialAnimation on color {
                    loops: Animation.Infinite
                    ColorAnimation { to: Colors.tertiary; duration: 2500 }
                    ColorAnimation { to: Colors.secondary; duration: 2500 }
                    ColorAnimation { to: Colors.primary; duration: 2500 }
                }
            }
            Text { text: "What can I do for you?"; font.pixelSize: 24; color: Colors.onSurfaceVariant }
            Grid {
                columns: 2; spacing: 8; width: parent.width
                Repeater {
                    model: [
                        { q: "How do I change my wallpaper?", icon: "wallpaper", bg: Colors.primaryContainer, fg: Colors.onPrimaryContainer },
                        { q: "Explain what Flatpak is", icon: "deployed_code", bg: Colors.tertiaryContainer, fg: Colors.onTertiaryContainer },
                        { q: "Write a short email saying I'm running late", icon: "edit_note", bg: Colors.secondaryContainer, fg: Colors.onSecondaryContainer },
                        { q: "What's a good free photo editor?", icon: "photo_camera", bg: Colors.tertiary, fg: Colors.onTertiary }
                    ]
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: (parent.width - 8) / 2; height: 108
                        radius: cardMa.containsMouse ? 16 : 22
                        color: modelData.bg
                        scale: cardMa.pressed ? 0.95 : 1
                        opacity: win.open ? 1 : 0
                        Behavior on opacity { SequentialAnimation { PauseAnimation { duration: index * 60 } NumberAnimation { duration: Motion.long } } }
                        Behavior on radius { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.3 } }
                        Rectangle {
                            x: 14; y: 14; width: 34; height: 34; radius: 17; color: Qt.rgba(1, 1, 1, 0.35)
                            Text { anchors.centerIn: parent; text: modelData.icon; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: modelData.fg }
                        }
                        Text {
                            x: 14; width: parent.width - 28; anchors { bottom: parent.bottom; bottomMargin: 12 }
                            text: modelData.q; wrapMode: Text.Wrap; font.pixelSize: 13; color: modelData.fg
                        }
                        MouseArea { id: cardMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.ask(modelData.q) }
                    }
                }
            }
        }

        // conversation
        ListView {
            id: list
            anchors { top: header.bottom; bottom: composer.top; left: parent.left; right: parent.right; margins: 16 }
            clip: true; spacing: 10
            model: msgs
            delegate: Item {
                required property string role
                required property string text
                required property bool err
                width: list.width
                height: bubble.height
                Rectangle {
                    visible: role !== "user"
                    width: 28; height: 28; radius: 14
                    gradient: Gradient {
                        GradientStop { position: 0; color: Colors.primary }
                        GradientStop { position: 1; color: Colors.tertiary }
                    }
                    Text { anchors.centerIn: parent; text: "auto_awesome"; font.family: "Material Symbols Rounded"; font.pixelSize: 16; color: "white" }
                }
                Rectangle {
                    id: bubble
                    readonly property bool mine: role === "user"
                    anchors.right: mine ? parent.right : undefined
                    anchors.left: mine ? undefined : parent.left
                    anchors.leftMargin: mine ? 0 : 36
                    width: Math.min(body.implicitWidth + 32, list.width * (mine ? 0.8 : 1) - (mine ? 0 : 36))
                    height: body.implicitHeight + 24
                    radius: 20
                    topLeftRadius: mine ? 20 : 6
                    bottomRightRadius: mine ? 6 : 20
                    color: err ? Colors.errorContainer : mine ? Colors.primary : Colors.surfaceContainerHigh
                    Text {
                        id: body
                        x: 16; y: 12; width: parent.width - 32
                        text: parent.parent.text || "…"
                        wrapMode: Text.Wrap
                        textFormat: parent.mine ? Text.PlainText : Text.MarkdownText
                        font.pixelSize: 14
                        color: err ? Colors.onErrorContainer : parent.mine ? Colors.onPrimary : Colors.onSurface
                    }
                }
            }
        }

        // composer
        Rectangle {
            id: composer
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 16 }
            height: 56; radius: 28
            color: Colors.surfaceContainerHighest
            border.width: 2
            border.color: win.busy ? Colors.tertiary : (input.activeFocus ? Colors.primary : "transparent")
            Behavior on border.color { ColorAnimation { duration: Motion.medium } }
            TextField {
                id: input
                anchors { left: parent.left; right: send.left; verticalCenter: parent.verticalCenter; leftMargin: 20 }
                placeholderText: win.busy ? "Thinking…" : "Ask anything"
                color: Colors.onSurface
                placeholderTextColor: Colors.onSurfaceVariant
                font.pixelSize: 15
                background: null
                onAccepted: win.ask(text)
                Keys.onEscapePressed: win.open = false
            }
            Rectangle {
                id: send
                anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 6 }
                width: 44; height: 44; radius: input.text.trim() && !win.busy ? 14 : 22
                Behavior on radius { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
                color: input.text.trim() && !win.busy ? Colors.primary : Colors.surfaceContainerHigh
                Behavior on color { ColorAnimation { duration: Motion.short } }
                Text {
                    anchors.centerIn: parent; font.family: "Material Symbols Rounded"; font.pixelSize: 22
                    text: win.busy ? "progress_activity" : "arrow_upward"
                    color: input.text.trim() && !win.busy ? Colors.onPrimary : Colors.onSurfaceVariant
                    RotationAnimation on rotation { running: win.busy; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
                }
                MouseArea { anchors.fill: parent; onClicked: win.ask(input.text) }
            }
        }
    }
}
