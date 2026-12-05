pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Frosted-glass surfaces. Hyprland blurs everything behind materialos-* layers (see hyprland.conf);
// these are the translucent fills that let it show. Toggle: Settings > Wallpaper & style > Blur.
Singleton {
    id: g
    property bool enabled: (state.text().trim() || "on") !== "off"
    readonly property real barAlpha: enabled ? 0.55 : 1
    readonly property real panelAlpha: enabled ? 0.62 : 1
    readonly property real tileAlpha: enabled ? 0.6 : 1
    readonly property color edge: enabled ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
    function bar(c) { return Qt.alpha(c, barAlpha) }
    function panel(c) { return Qt.alpha(c, panelAlpha) }
    function tile(c) { return Qt.alpha(c, tileAlpha) }

    FileView {
        id: state
        path: Quickshell.env("HOME") + "/.local/state/materialos/blur"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
    }
}
