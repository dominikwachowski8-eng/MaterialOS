import QtQuick
import "../"

// Android-style toggle tile: pill shape, morphs color + corner radius when active
Rectangle {
    id: tile
    property string icon
    property string label
    property string subLabel: active ? "On" : "Off"
    property bool active: false
    signal toggled()

    implicitHeight: 72
    radius: active ? 20 : height / 2
    color: active ? Colors.primary : Glass.tile(Colors.surfaceContainerHigh)
    Behavior on radius { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }
    Behavior on color { ColorAnimation { duration: Motion.short } }

    Row {
        anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
        spacing: 12
        Text {
            text: tile.icon
            font { family: "Material Symbols Rounded"; pixelSize: 24 }
            color: tile.active ? Colors.onPrimary : Colors.onSurface
            anchors.verticalCenter: parent.verticalCenter
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text { text: tile.label; color: tile.active ? Colors.onPrimary : Colors.onSurface; font { family: "Roboto Flex"; pixelSize: 14; weight: Font.Medium } elide: Text.ElideRight; width: tile.width - 80 }
            Text { text: tile.subLabel; color: tile.active ? Colors.onPrimary : Colors.onSurfaceVariant; opacity: 0.8; font { family: "Roboto Flex"; pixelSize: 12 } elide: Text.ElideRight; width: tile.width - 80 }
        }
    }

    scale: mouse.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: Motion.short; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
    MouseArea { id: mouse; anchors.fill: parent; onClicked: tile.toggled() }
}
