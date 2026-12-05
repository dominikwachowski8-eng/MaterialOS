import QtQuick
import Quickshell
import Quickshell.Widgets
import "../"

Item {
    id: root
    property var entry
    signal activated()
    signal hovered()
    width: 120; height: 116

    Rectangle {
        anchors.fill: parent; anchors.margins: 2
        radius: 20
        color: Colors.onSurface
        opacity: mouse.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.short } }
    }
    Column {
        anchors.centerIn: parent
        spacing: 8
        // circular adaptive-icon plate, like Pixel's themed icons
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 60; height: 60; radius: 30
            color: Colors.surfaceContainerHigh
            scale: mouse.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: Motion.short; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
            IconImage {
                anchors.centerIn: parent
                implicitSize: 44
                source: Quickshell.iconPath(root.entry?.icon ?? "", "application-x-executable")
            }
        }
        Text {
            width: 108
            horizontalAlignment: Text.AlignHCenter
            text: root.entry?.name ?? ""
            color: Colors.onSurface
            elide: Text.ElideRight
            maximumLineCount: 2; wrapMode: Text.Wrap
            font { family: "Roboto Flex"; pixelSize: 13 }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.hovered()
        onClicked: root.activated()
    }
}
