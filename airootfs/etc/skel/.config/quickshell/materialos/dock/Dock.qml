import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../"

// Floating pill dock. Pinned apps live in ~/.config/materialos/dock.json ({"pinned":[...desktop ids...], "autohide": false})
PanelWindow {
    id: dock
    WlrLayershell.namespace: "materialos-dock"
    anchors { bottom: true }
    margins.bottom: shown ? 10 : (Notifs.revealed ? -(row.height - 4) : -(row.height + 40))
    implicitWidth: row.width + 24
    implicitHeight: row.height + 16
    exclusiveZone: cfg.autohide ? 0 : implicitHeight + 10
    color: "transparent"

    property var cfg: ({ pinned: ["org.gnome.Nautilus", "chromium", "foot", "org.gnome.TextEditor", "org.gnome.Software", "materialos-settings"], autohide: false })
    FileView {
        path: Quickshell.env("HOME") + "/.config/materialos/dock.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { dock.cfg = Object.assign(dock.cfg, JSON.parse(text())) } catch (e) {} }
    }

    property bool hovered: hover.containsMouse
    readonly property bool shown: Notifs.revealed && (!cfg.autohide || hovered)
    Behavior on margins.bottom { NumberAnimation { duration: Motion.long; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }

    // pinned first, then running unpinned apps
    readonly property var running: ToplevelManager.toplevels.values
    function windowsFor(id) { return running.filter(t => (t.appId ?? "").toLowerCase() === id.toLowerCase()) }
    readonly property var items: {
        const ids = cfg.pinned.slice()
        for (const t of running) if (t.appId && !ids.some(i => i.toLowerCase() === t.appId.toLowerCase())) ids.push(t.appId)
        return ids
    }

    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 0
        radius: Look.ios ? 34 : height / 2
        Behavior on radius { NumberAnimation { duration: Motion.medium } }
        color: Glass.panel(Colors.surfaceContainer)
        border.width: 1
        border.color: Glass.enabled ? Glass.edge : Qt.alpha(Colors.outline, 0.15)
        Behavior on color { ColorAnimation { duration: Motion.medium } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Look.ios ? 12 : 6
        // app drawer button, then a divider before the pinned apps
        Item {
            width: Look.ios ? 62 : 52; height: Look.ios ? 68 : 56
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Look.ios ? 58 : 48; height: width
                radius: Look.ios ? 14 : (dm.containsMouse ? 16 : 24)
                color: Look.ios ? "#636366" : Colors.primary
                Behavior on radius { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
                scale: dm.pressed ? 0.88 : (dm.containsMouse ? 1.08 : 1)
                Behavior on scale { SpringAnimation { spring: 4; damping: 0.3 } }
                Text {
                    anchors.centerIn: parent
                    text: "apps"; font.family: "Material Symbols Rounded"; font.pixelSize: 28
                    color: Look.ios ? "white" : Colors.onPrimary
                }
            }
            MouseArea {
                id: dm
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Quickshell.execDetached(["quickshell", "-c", "materialos", "ipc", "call", "launcher", "toggle"])
            }
        }
        Rectangle { visible: !Look.ios; width: 1; height: 32; anchors.verticalCenter: parent.verticalCenter; color: Qt.alpha(Colors.outline, 0.4) }
        Repeater {
            model: dock.items
            Item {
                id: slot
                required property string modelData
                readonly property var entry: DesktopEntries.byId(modelData) ?? DesktopEntries.heuristicLookup?.(modelData) ?? null
                readonly property var wins: dock.windowsFor(modelData)
                readonly property bool active: wins.some(w => w.activated)
                width: Look.ios ? 62 : 52; height: Look.ios ? 68 : 56

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Look.ios ? 58 : 48; height: width
                    // iOS-style: plain squircle icons, no highlight; Material: tonal pill for the focused app
                    radius: Look.ios ? 14 : (slot.active ? 16 : 24)
                    color: Look.ios ? "transparent" : slot.active ? Colors.primaryContainer : (m.containsMouse ? Colors.surfaceContainerHigh : "transparent")
                    Behavior on radius { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
                    Behavior on color { ColorAnimation { duration: Motion.short } }
                    scale: m.pressed ? 0.88 : (m.containsMouse ? 1.08 : 1)
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.3 } }
                    IconImage {
                        anchors.centerIn: parent; implicitSize: Look.ios ? 56 : 36
                        source: Quickshell.iconPath(slot.entry?.icon ?? slot.modelData, "application-x-executable")
                    }
                }
                // running indicator: dot, stretches to a pill when focused
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    visible: slot.wins.length > 0
                    height: Look.ios ? 5 : 4; radius: height / 2
                    width: Look.ios ? 5 : (slot.active ? 16 : 4)
                    color: Look.ios ? Qt.alpha("white", 0.9) : Colors.primary
                    Behavior on width { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
                }
                MouseArea {
                    id: m
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: e => {
                        if (e.button === Qt.MiddleButton || slot.wins.length === 0) { slot.entry?.execute(); return }
                        // cycle through this app's windows
                        const i = slot.wins.findIndex(w => w.activated)
                        slot.wins[(i + 1) % slot.wins.length].activate()
                    }
                }
            }
        }
    }
}
