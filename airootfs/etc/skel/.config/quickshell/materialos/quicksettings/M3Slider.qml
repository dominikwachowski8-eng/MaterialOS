import QtQuick
import "../"

// Material 3 expressive slider: thick rounded track, icon inside the active part
Item {
    id: s
    property real value: 0.5          // 0..1
    property string icon
    signal moved(real v)
    implicitHeight: 48

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Glass.tile(Colors.surfaceContainerHigh)
        clip: true
        Rectangle {
            height: parent.height
            width: Math.max(parent.height, parent.width * s.value)
            radius: height / 2
            color: Colors.primary
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: Motion.short; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        }
        Text {
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            text: s.icon
            font { family: "Material Symbols Rounded"; pixelSize: 22 }
            color: Colors.onPrimary
        }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        function update(x) { const v = Math.max(0, Math.min(1, x / width)); s.value = v; s.moved(v) }
        onPressed: e => update(e.x)
        onPositionChanged: e => update(e.x)
        onWheel: w => update(width * s.value + (w.angleDelta.y > 0 ? 1 : -1) * width * 0.05)
    }
}
