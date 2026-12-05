import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../"

// Swipe left/right to dismiss; springs back if not dragged far enough
Item {
    id: root
    required property var notif
    property bool popup: false
    signal dismissed()

    implicitHeight: card.implicitHeight
    height: gone ? 0 : implicitHeight
    clip: gone
    property bool gone: false
    Behavior on height { NumberAnimation { duration: Motion.medium; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.emphasizedDecel } }

    function dismiss(dir) {
        gone = true
        card.x = dir * (width + 40)
        removeTimer.start()
    }
    Timer { id: removeTimer; interval: Motion.medium; onTriggered: root.dismissed() }

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: body.implicitHeight + 32
        radius: 16
        color: root.notif.urgency === NotificationUrgency.Critical ? Colors.errorContainer
             : root.popup ? Glass.panel(Colors.surfaceContainerHigh) : Glass.tile(Colors.surfaceContainer)
        opacity: 1 - Math.min(Math.abs(x) / width, 1) * 0.8
        Behavior on x { enabled: !drag.drag.active; SpringAnimation { spring: 3.5; damping: 0.32; epsilon: 0.5 } }

        MouseArea {
            id: drag
            anchors.fill: parent
            drag.target: card
            drag.axis: Drag.XAxis
            onReleased: Math.abs(card.x) > card.width * 0.35 ? root.dismiss(Math.sign(card.x)) : card.x = 0
            onClicked: { const d = root.notif.actions.find(a => a.identifier === "default"); if (d) d.invoke() }
        }

        RowLayout {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignTop
                width: 40; height: 40; radius: 20
                color: Colors.primaryContainer
                clip: true
                Image {
                    id: img; anchors.fill: parent
                    source: root.notif.image; visible: status === Image.Ready
                    fillMode: Image.PreserveAspectCrop
                }
                IconImage {
                    anchors.centerIn: parent; implicitSize: 24
                    visible: !img.visible && source != ""
                    source: root.notif.appIcon ? Quickshell.iconPath(root.notif.appIcon, true) : ""
                }
                Text {
                    anchors.centerIn: parent
                    visible: !img.visible && !root.notif.appIcon
                    text: "notifications"; color: Colors.onPrimaryContainer
                    font { family: "Material Symbols Rounded"; pixelSize: 22 }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: root.notif.appName || "System"; color: Colors.onSurfaceVariant; font { family: "Roboto Flex"; pixelSize: 12 } }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "close"; color: Colors.onSurfaceVariant
                        font { family: "Material Symbols Rounded"; pixelSize: 18 }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.dismiss(1) }
                    }
                }
                Text { Layout.fillWidth: true; text: root.notif.summary; color: Colors.onSurface; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                       font { family: "Roboto Flex"; pixelSize: 15; weight: Font.DemiBold } }
                Text { Layout.fillWidth: true; visible: text !== ""; text: root.notif.body; textFormat: Text.StyledText; color: Colors.onSurfaceVariant
                       wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; font { family: "Roboto Flex"; pixelSize: 13 } }
                Flow {
                    Layout.fillWidth: true; Layout.topMargin: 8
                    visible: actions.count > 0
                    spacing: 8
                    Repeater {
                        id: actions
                        model: root.notif.actions.filter(a => a.identifier !== "default")
                        Rectangle {
                            required property var modelData
                            height: 32; radius: 16; width: lbl.implicitWidth + 28
                            color: Colors.secondaryContainer
                            Text { id: lbl; anchors.centerIn: parent; text: parent.modelData.text; color: Colors.onSecondaryContainer; font { family: "Roboto Flex"; pixelSize: 13; weight: Font.Medium } }
                            MouseArea { anchors.fill: parent; onClicked: parent.modelData.invoke() }
                        }
                    }
                }
            }
        }
    }
}
