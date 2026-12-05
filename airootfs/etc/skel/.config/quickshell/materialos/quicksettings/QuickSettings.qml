import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "../"

PanelWindow {
    id: win
    property bool open: false

    WlrLayershell.namespace: "materialos-quicksettings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: true; right: true; bottom: true; left: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: open || slide.running

    function toggle() { open = !open; if (open) refresh() }

    IpcHandler {
        target: "quicksettings"
        function toggle(): void { win.toggle() }
        function close(): void { win.open = false }
    }

    // ---------- state (refreshed when opened) ----------
    property bool wifiOn: false
    property string wifiName: ""
    property bool nightLight: false
    property bool darkMode: true
    property real brightness: 0.5

    Process { id: wifiQuery; command: ["sh", "-c", "nmcli -t radio wifi; nmcli -t -f active,ssid dev wifi | grep '^yes' | cut -d: -f2"]
        stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); win.wifiOn = l[0] === "enabled"; win.wifiName = l[1] ?? "" } } }
    Process { id: modeQuery; command: ["sh", "-c", "cat ~/.local/state/materialos/mode"]
        stdout: StdioCollector { onStreamFinished: win.darkMode = text.trim() !== "light" } }
    Process { id: nightQuery; command: ["pgrep", "-x", "hyprsunset"]; onExited: code => win.nightLight = code === 0 }
    Process { id: brightQuery; command: ["sh", "-c", "echo $(brightnessctl g) $(brightnessctl m)"]
        stdout: StdioCollector { onStreamFinished: { const [c, m] = text.trim().split(" ").map(Number); if (m) win.brightness = c / m } } }
    function refresh() { wifiQuery.running = true; modeQuery.running = true; nightQuery.running = true; brightQuery.running = true }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    // ---------- audio ----------
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }

    // ---------- scrim: click outside to close ----------
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: win.open ? 0.25 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.medium } }
        MouseArea { anchors.fill: parent; onClicked: win.open = false }
    }

    // ---------- sheet ----------
    Rectangle {
        id: sheet
        width: 420
        height: col.implicitHeight + 40
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: win.open ? 52 : -height - 20
        Behavior on y { NumberAnimation { id: slide; duration: win.open ? Motion.long : Motion.medium; easing.type: Easing.BezierSpline
            easing.bezierCurve: win.open ? Motion.emphasizedDecel : Motion.emphasizedAccel } }
        radius: 28
        color: Glass.panel(Colors.surfaceContainer)
        border.width: 1; border.color: Glass.edge
        focus: win.open
        Keys.onEscapePressed: win.open = false
        MouseArea { anchors.fill: parent }   // swallow clicks so the scrim doesn't close us

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 12

            // header: time + date
            RowLayout {
                SystemClock { id: clk; precision: SystemClock.Minutes }
                Text { text: Qt.formatDateTime(clk.date, "HH:mm"); color: Colors.onSurface; font { family: "Roboto Flex"; pixelSize: 32; weight: Font.Normal } }
                Text { text: Qt.formatDateTime(clk.date, "ddd, d MMM"); color: Colors.onSurfaceVariant; font { family: "Roboto Flex"; pixelSize: 14 }; Layout.leftMargin: 8; Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 6 }
                Item { Layout.fillWidth: true }
                Text { text: "settings"; color: Colors.onSurfaceVariant; font { family: "Material Symbols Rounded"; pixelSize: 22 }
                    MouseArea { anchors.fill: parent; onClicked: { win.run("materialos-settings wallpaper || gnome-control-center"); win.open = false } } }
            }

            M3Slider {
                Layout.fillWidth: true
                icon: "brightness_6"
                value: win.brightness
                onMoved: v => win.run("brightnessctl -q s " + Math.max(1, Math.round(v * 100)) + "%")
            }
            M3Slider {
                Layout.fillWidth: true
                icon: win.sink?.audio?.muted ? "volume_off" : "volume_up"
                value: win.sink?.audio?.volume ?? 0
                onMoved: v => { if (win.sink?.audio) win.sink.audio.volume = v }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2; rowSpacing: 8; columnSpacing: 8
                Tile {
                    Layout.fillWidth: true
                    icon: win.wifiOn ? "wifi" : "wifi_off"; label: "Internet"
                    active: win.wifiOn; subLabel: win.wifiOn ? (win.wifiName || "Not connected") : "Off"
                    onToggled: { win.run("nmcli radio wifi " + (win.wifiOn ? "off" : "on")); win.wifiOn = !win.wifiOn }
                }
                Tile {
                    readonly property var adapter: Bluetooth.defaultAdapter
                    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
                    Layout.fillWidth: true
                    icon: adapter?.enabled ? "bluetooth" : "bluetooth_disabled"; label: "Bluetooth"
                    active: adapter?.enabled ?? false
                    subLabel: !active ? "Off" : connected.length ? connected[0].name : "On"
                    onToggled: if (adapter) adapter.enabled = !adapter.enabled
                }
                Tile {
                    Layout.fillWidth: true
                    icon: "do_not_disturb_on"; label: "Do Not Disturb"
                    active: Notifs.dnd; onToggled: Notifs.dnd = !Notifs.dnd
                }
                Tile {
                    // dark theme, blur and the Material / iOS-style look live in Settings → Appearance
                    Layout.fillWidth: true
                    property bool on: false
                    icon: on ? "flight" : "airplanemode_inactive"; label: "Airplane mode"
                    active: on; subLabel: on ? "On" : "Off"
                    onToggled: { on = !on; win.run("rfkill " + (on ? "block" : "unblock") + " all") }
                }
                Tile {
                    Layout.fillWidth: true
                    icon: "nightlight"; label: "Night Light"
                    active: win.nightLight
                    onToggled: { win.run(win.nightLight ? "pkill -x hyprsunset" : "hyprsunset -t 4000"); win.nightLight = !win.nightLight }
                }
                Tile {
                    Layout.fillWidth: true
                    icon: win.sink?.audio?.muted ? "volume_off" : "volume_up"; label: "Sound"
                    active: !(win.sink?.audio?.muted ?? true); subLabel: active ? "On" : "Muted"
                    onToggled: if (win.sink?.audio) win.sink.audio.muted = !win.sink.audio.muted
                }
            }

            MediaCard { Layout.fillWidth: true }
        }
    }
}
