import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../"

// Toasts in the top-right corner
PanelWindow {
    WlrLayershell.namespace: "materialos-popups"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { top: true; right: true }
    margins { top: 8; right: 12 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 400
    implicitHeight: Math.max(1, col.implicitHeight)
    color: "transparent"
    visible: Notifs.popups.length > 0 && !Notifs.centerOpen

    Column {
        id: col
        width: parent.width
        spacing: 8
        Repeater {
            model: Notifs.popups
            NotificationCard {
                id: c
                required property var modelData
                notif: modelData
                popup: true
                width: col.width
                onDismissed: Notifs.hidePopup(modelData)    // swipe on a toast = hide, still in center
                // entrance: slide in from the right
                transform: Translate { id: tr; x: 420 }
                Component.onCompleted: enter.start()
                NumberAnimation { id: enter; target: tr; property: "x"; to: 0; duration: Motion.long; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel }
                Timer {
                    running: c.modelData.urgency !== NotificationUrgency.Critical
                    interval: 6000
                    onTriggered: Notifs.hidePopup(c.modelData)
                }
            }
        }
    }
}
