import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts
import "."

PanelWindow {
    id: bar
    WlrLayershell.namespace: "materialos-bar"
    anchors { top: true; left: true; right: true }
    implicitHeight: 40
    // slides down from above the screen when the session is revealed (after unlock / login)
    margins.top: Notifs.revealed ? 0 : -implicitHeight - 8
    Behavior on margins.top { NumberAnimation { duration: Motion.long; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
    color: Glass.bar(Colors.surface)
    Behavior on color { ColorAnimation { duration: Motion.medium } }

    // ---- left: workspace pills ----
    Row {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 6
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: 15
            color: appsMouse.containsMouse ? Colors.primaryContainer : "transparent"
            Behavior on color { ColorAnimation { duration: Motion.short } }
            Text { anchors.centerIn: parent; text: "apps"; color: Colors.onSurface; font { family: "Material Symbols Rounded"; pixelSize: 20 } }
            MouseArea { id: appsMouse; anchors.fill: parent; hoverEnabled: true
                onClicked: Quickshell.execDetached(["quickshell", "-c", "materialos", "ipc", "call", "launcher", "toggle"]) }
        }
        Item { width: 4; height: 1 }
        Repeater {
            model: 5
            Rectangle {
                required property int index
                readonly property int wsId: index + 1
                readonly property bool active: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId
                readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === wsId)
                height: 12; radius: height / 2
                width: active ? 36 : 12
                color: active ? Colors.primary : occupied ? Colors.onSurfaceVariant : Colors.outline
                opacity: active || occupied ? 1 : 0.4
                anchors.verticalCenter: parent.verticalCenter
                Behavior on width { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
                Behavior on color { ColorAnimation { duration: Motion.short } }
                MouseArea { anchors.fill: parent; onClicked: Hyprland.dispatch("workspace " + parent.wsId) }
            }
        }
    }

    // ---- center: clock pill ----
    Rectangle {
        anchors.centerIn: parent
        height: 30; radius: 15
        width: clock.implicitWidth + 28
        color: Colors.secondaryContainer
        SystemClock { id: sysClock; precision: SystemClock.Minutes }
        Text {
            id: clock
            anchors.centerIn: parent
            text: Qt.formatDateTime(sysClock.date, "ddd d MMM  HH:mm")
            color: Colors.onSecondaryContainer
            font { family: "Roboto Flex"; pixelSize: 14; weight: Font.Medium }
        }
    }

    // ---- right: tray ----
    Row {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 8
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: 15
            color: bellMouse.containsMouse || Notifs.centerOpen ? Colors.surfaceContainerHigh : "transparent"
            Text { anchors.centerIn: parent; color: Colors.onSurface; font { family: "Material Symbols Rounded"; pixelSize: 18 }
                   text: Notifs.dnd ? "notifications_off" : Notifs.list.length ? "notifications_unread" : "notifications" }
            Rectangle {
                visible: Notifs.list.length > 0 && !Notifs.dnd
                anchors { right: parent.right; top: parent.top; margins: 3 }
                width: Math.max(14, cnt.implicitWidth + 6); height: 14; radius: 7; color: Colors.error
                Text { id: cnt; anchors.centerIn: parent; text: Notifs.list.length; color: Colors.onError; font { family: "Roboto Flex"; pixelSize: 9; weight: Font.Bold } }
            }
            MouseArea { id: bellMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.centerOpen = !Notifs.centerOpen }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            height: 30; radius: 15; width: icons.implicitWidth + 24
            color: qsMouse.containsMouse ? Colors.surfaceContainerHigh : "transparent"
            Behavior on color { ColorAnimation { duration: Motion.short } }
            Row {
                id: icons; anchors.centerIn: parent; spacing: 6
                Repeater {
                    model: ["wifi", "volume_up", "battery_full"]
                    Text { required property string modelData; text: modelData; color: Colors.onSurface; font { family: "Material Symbols Rounded"; pixelSize: 18 } }
                }
            }
            MouseArea { id: qsMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(["quickshell", "-c", "materialos", "ipc", "call", "quicksettings", "toggle"]) }
        }
        Repeater {
            model: SystemTray.items
            Image {
                required property var modelData
                source: modelData.icon
                width: 18; height: 18; sourceSize: Qt.size(18, 18)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: e => e.button === Qt.LeftButton ? modelData.activate() : modelData.display(bar, mouseX, mouseY)
                }
            }
        }
    }
}
