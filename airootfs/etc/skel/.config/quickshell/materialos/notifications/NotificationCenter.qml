import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"

PanelWindow {
    id: win
    WlrLayershell.namespace: "materialos-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Notifs.centerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: Notifs.centerOpen || slide.running

    IpcHandler {
        target: "notifications"
        function toggle(): void { Notifs.centerOpen = !Notifs.centerOpen }
        function clear(): void { Notifs.clearAll() }
        function dnd(): void { Notifs.dnd = !Notifs.dnd }
    }

    Rectangle {
        anchors.fill: parent; color: "black"
        opacity: Notifs.centerOpen ? 0.25 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.medium } }
        MouseArea { anchors.fill: parent; onClicked: Notifs.centerOpen = false }
    }

    Rectangle {
        id: sheet
        width: 440
        anchors { top: parent.top; bottom: parent.bottom; topMargin: 52; bottomMargin: 12 }
        x: Notifs.centerOpen ? parent.width - width - 12 : parent.width + 20
        Behavior on x { NumberAnimation { id: slide; duration: Notifs.centerOpen ? Motion.long : Motion.medium; easing.type: Easing.BezierSpline
            easing.bezierCurve: Notifs.centerOpen ? Motion.emphasizedDecel : Motion.emphasizedAccel } }
        radius: 28
        color: Glass.panel(Colors.surfaceContainerLow)
        border.width: 1; border.color: Glass.edge
        focus: Notifs.centerOpen
        Keys.onEscapePressed: Notifs.centerOpen = false
        MouseArea { anchors.fill: parent }

        RowLayout {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            Text { text: "Notifications"; color: Colors.onSurface; font { family: "Roboto Flex"; pixelSize: 22 } }
            Item { Layout.fillWidth: true }
            Rectangle {
                height: 36; radius: 18; width: dndLbl.implicitWidth + 28
                color: Notifs.dnd ? Colors.primary : Colors.surfaceContainerHigh
                Text { id: dndLbl; anchors.centerIn: parent; text: "do_not_disturb_on"; color: Notifs.dnd ? Colors.onPrimary : Colors.onSurface; font { family: "Material Symbols Rounded"; pixelSize: 20 } }
                MouseArea { anchors.fill: parent; onClicked: Notifs.dnd = !Notifs.dnd }
            }
            Rectangle {
                visible: Notifs.list.length > 0
                height: 36; radius: 18; width: clearLbl.implicitWidth + 32
                color: Colors.secondaryContainer
                Text { id: clearLbl; anchors.centerIn: parent; text: "Clear all"; color: Colors.onSecondaryContainer; font { family: "Roboto Flex"; pixelSize: 14; weight: Font.Medium } }
                MouseArea { anchors.fill: parent; onClicked: Notifs.clearAll() }
            }
        }

        Flickable {
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom; margins: 16; topMargin: 16 }
            contentHeight: groups.implicitHeight
            clip: true
            Column {
                id: groups
                width: parent.width
                spacing: 16
                Repeater {
                    model: Notifs.groups
                    Column {
                        id: grp
                        required property var modelData
                        property bool expanded: modelData.items.length <= 2
                        width: groups.width
                        spacing: 4
                        RowLayout {
                            width: parent.width
                            Text { text: grp.modelData.app; color: Colors.primary; font { family: "Roboto Flex"; pixelSize: 13; weight: Font.DemiBold } Layout.leftMargin: 8 }
                            Item { Layout.fillWidth: true }
                            Text {
                                visible: grp.modelData.items.length > 2
                                text: grp.expanded ? "expand_less" : (grp.modelData.items.length + "  ")
                                color: Colors.onSurfaceVariant
                                font { family: grp.expanded ? "Material Symbols Rounded" : "Roboto Flex"; pixelSize: grp.expanded ? 20 : 13 }
                                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: grp.expanded = !grp.expanded }
                            }
                        }
                        Repeater {
                            model: grp.expanded ? grp.modelData.items : grp.modelData.items.slice(0, 1)
                            NotificationCard {
                                required property var modelData
                                required property int index
                                width: grp.width
                                notif: modelData
                                onDismissed: modelData.dismiss()
                            }
                        }
                        // stacked-cards hint when collapsed
                        Rectangle {
                            visible: !grp.expanded
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 24; height: 8; radius: 4
                            color: Colors.surfaceContainerHigh
                            MouseArea { anchors.fill: parent; onClicked: grp.expanded = true }
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 120
                visible: Notifs.list.length === 0
                horizontalAlignment: Text.AlignHCenter
                text: "<span style='font-family:\"Material Symbols Rounded\";font-size:48px'>notifications_off</span><br>No notifications"
                textFormat: Text.RichText
                color: Colors.onSurfaceVariant
                font { family: "Roboto Flex"; pixelSize: 15 }
            }
        }
    }
}
