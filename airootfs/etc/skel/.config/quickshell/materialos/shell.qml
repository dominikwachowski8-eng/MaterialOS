import Quickshell
import QtQuick
import "quicksettings"
import "launcher"
import "notifications"
import "dock"
import "assistant"
import "."

import Quickshell.Io

ShellRoot {
    IpcHandler {
        target: "shell"
        function hide(): void { Notifs.revealed = false }
        function reveal(): void { Notifs.revealed = true }
    }
    // login reveal: bar slides down, dock slides up, shortly after the session starts
    Timer { running: true; interval: 450; onTriggered: Notifs.revealed = true }
    Variants {
        model: Quickshell.screens
        Bar { required property var modelData; screen: modelData }
    }
    QuickSettings {}
    Launcher {}
    NotificationCenter {}
    Popups {}
    Dock {}
    Assistant {}
}
