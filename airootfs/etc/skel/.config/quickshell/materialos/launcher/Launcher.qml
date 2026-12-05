import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"

// Pixel-style full-screen app drawer: search pill on top, icon grid below
PanelWindow {
    id: win
    property bool open: false
    property string query: ""

    WlrLayershell.namespace: "materialos-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || slide.running

    function toggle() { open = !open; if (open) { search.text = ""; grid.currentIndex = 0; search.forceActiveFocus() } }

    IpcHandler {
        target: "launcher"
        function toggle(): void { win.toggle() }
        function close(): void { win.open = false }
    }

    // ---------- launch counts: frequently used apps sort first ----------
    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.local/state/materialos/launcher-usage.json"
        watchChanges: false
        blockLoading: true
    }
    property var usage: { try { return JSON.parse(usageFile.text()) } catch (e) { return {} } }
    function launch(entry) {
        if (!entry) return
        const u = Object.assign({}, usage); u[entry.id] = (u[entry.id] ?? 0) + 1; usage = u
        usageFile.setText(JSON.stringify(u))
        entry.execute()
        open = false
    }

    // ---------- filtering + ranking ----------
    function score(e, q) {
        const name = e.name.toLowerCase()
        if (name.startsWith(q)) return 100
        if (name.split(/\s+/).some(w => w.startsWith(q))) return 80
        if (name.includes(q)) return 60
        const hay = [e.genericName, e.comment, ...(e.keywords ?? [])].join(" ").toLowerCase()
        if (hay.includes(q)) return 30
        let i = 0; for (const c of name) if (c === q[i]) i++   // subsequence match: "gte" -> GNOME Text Editor
        return i === q.length ? 10 : 0
    }
    readonly property var apps: {
        const q = query.trim().toLowerCase()
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay)
        if (!q) return all.slice().sort((a, b) => a.name.localeCompare(b.name))
        return all.map(e => ({ e, s: score(e, q) + Math.min(usage[e.id] ?? 0, 20) }))
                  .filter(x => x.s > 20 || (x.s > 0 && q.length > 1))
                  .sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
                  .map(x => x.e)
    }
    readonly property var suggestions: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && (usage[e.id] ?? 0) > 0)
        .sort((a, b) => usage[b.id] - usage[a.id]).slice(0, 5)

    // ---------- scrim ----------
    Rectangle {
        anchors.fill: parent
        color: Colors.surface
        opacity: win.open ? 0.6 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.medium } }
        MouseArea { anchors.fill: parent; onClicked: win.open = false }
    }

    // ---------- drawer ----------
    Rectangle {
        id: drawer
        width: Math.min(parent.width - 96, 1100)
        height: parent.height - 120
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.open ? 60 : parent.height
        opacity: win.open ? 1 : 0
        Behavior on y { NumberAnimation { id: slide; duration: win.open ? Motion.long : Motion.medium; easing.type: Easing.BezierSpline
            easing.bezierCurve: win.open ? Motion.emphasizedDecel : Motion.emphasizedAccel } }
        Behavior on opacity { NumberAnimation { duration: Motion.medium } }
        radius: 28
        color: Glass.panel(Colors.surfaceContainer)
        border.width: 1; border.color: Glass.edge
        MouseArea { anchors.fill: parent }

        // search pill
        Rectangle {
            id: searchBox
            anchors { top: parent.top; topMargin: 28; horizontalCenter: parent.horizontalCenter }
            width: Math.min(parent.width - 56, 640); height: 56; radius: 28
            color: Glass.tile(Colors.surfaceContainerHigh)
            Text { id: searchIcon; anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                text: "search"; color: Colors.onSurfaceVariant; font { family: "Material Symbols Rounded"; pixelSize: 24 } }
            TextField {
                id: search
                anchors { left: searchIcon.right; leftMargin: 12; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                background: null
                placeholderText: "Search apps"
                placeholderTextColor: Colors.onSurfaceVariant
                color: Colors.onSurface
                selectionColor: Colors.primaryContainer
                font { family: "Roboto Flex"; pixelSize: 17 }
                onTextChanged: { win.query = text; grid.currentIndex = 0 }
                Keys.onEscapePressed: text ? text = "" : win.open = false
                Keys.onReturnPressed: win.launch(win.apps[grid.currentIndex])
                Keys.onEnterPressed: win.launch(win.apps[grid.currentIndex])
                Keys.onDownPressed: grid.moveCurrentIndexDown()
                Keys.onUpPressed: grid.moveCurrentIndexUp()
                Keys.onTabPressed: grid.moveCurrentIndexRight()
                Keys.onBacktabPressed: grid.moveCurrentIndexLeft()
                Keys.onRightPressed: e => { if (cursorPosition === text.length) grid.moveCurrentIndexRight(); else e.accepted = false }
                Keys.onLeftPressed: e => { if (cursorPosition === 0) grid.moveCurrentIndexLeft(); else e.accepted = false }
            }
        }

        // suggestion row (most used), hidden while searching
        Row {
            id: suggest
            visible: win.query === "" && win.suggestions.length > 0
            height: visible ? 120 : 0
            anchors { top: searchBox.bottom; topMargin: 20; horizontalCenter: parent.horizontalCenter }
            spacing: 8
            Repeater { model: win.suggestions; AppIcon { required property var modelData; entry: modelData; onActivated: win.launch(modelData) } }
        }
        Rectangle {
            visible: suggest.visible
            anchors { top: suggest.bottom; topMargin: 4; left: parent.left; right: parent.right; margins: 48 }
            height: 1; color: Colors.outline; opacity: 0.3
        }

        GridView {
            id: grid
            anchors { top: suggest.bottom; topMargin: suggest.visible ? 20 : 24; bottom: parent.bottom; bottomMargin: 16
                      horizontalCenter: parent.horizontalCenter }
            readonly property int cols: Math.max(3, Math.floor((drawer.width - 48) / 128))
            width: cols * 128
            cellWidth: 128; cellHeight: 120
            clip: true
            model: win.apps
            keyNavigationEnabled: true
            highlightMoveDuration: 0
            highlight: Rectangle { radius: 20; color: Colors.secondaryContainer; visible: win.query !== "" }
            delegate: AppIcon {
                required property var modelData
                required property int index
                entry: modelData
                onActivated: win.launch(modelData)
                onHovered: grid.currentIndex = index
                // staggered entrance
                opacity: win.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Motion.medium + Math.min(index, 24) * 12 } }
            }
            add: Transition { NumberAnimation { property: "scale"; from: 0.8; to: 1; duration: Motion.short; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }

            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                text: "No apps match “" + win.query + "”"
                color: Colors.onSurfaceVariant
                font { family: "Roboto Flex"; pixelSize: 15 }
            }
        }
    }
}
