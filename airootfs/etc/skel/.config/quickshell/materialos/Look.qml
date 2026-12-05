pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which look the shell uses: "material" (default) or "ios" (iOS-style). Set from Settings → Wallpaper & style.
Singleton {
    id: root
    property bool ios: false
    readonly property string font: ios ? "Inter" : "Roboto Flex"
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/materialos/look"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.ios = text().trim() === "ios"
        onLoadFailed: root.ios = false
    }
}
