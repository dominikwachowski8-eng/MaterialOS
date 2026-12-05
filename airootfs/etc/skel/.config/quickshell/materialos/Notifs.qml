pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification daemon (org.freedesktop.Notifications) + shared state
Singleton {
    id: root
    property bool dnd: false
    property bool centerOpen: false
    property bool revealed: false  // shell.qml reveals on start; materialos-lock hides/reveals around the lock screen
    property var popups: []
    readonly property var list: server.trackedNotifications.values

    // grouped by app, newest first
    readonly property var groups: {
        const g = {}
        for (const n of list) (g[n.appName || "System"] ??= []).push(n)
        return Object.keys(g).map(k => ({ app: k, items: g[k].slice().reverse() }))
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            n.closed.connect(() => root.hidePopup(n))
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [n, ...root.popups].slice(0, 4)
        }
    }

    function hidePopup(n) { popups = popups.filter(p => p !== n) }
    function clearAll() { for (const n of list.slice()) n.dismiss(); popups = [] }
}
