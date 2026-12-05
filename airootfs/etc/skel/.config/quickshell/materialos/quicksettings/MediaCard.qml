import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../"

// Media controls; background + accents tinted from the album art
Rectangle {
    id: card
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    visible: player !== null
    implicitHeight: visible ? 128 : 0
    radius: 28
    clip: true

    ColorQuantizer {
        id: quant
        source: card.player?.trackArtUrl ?? ""
        depth: 2              // 4 swatches
        rescaleSize: 64
    }
    readonly property color artColor: quant.colors.length > 0 ? quant.colors[0] : Colors.secondaryContainer
    readonly property color tint: Qt.tint(Colors.surfaceContainerHigh, Qt.alpha(artColor, 0.55))
    readonly property color fg: (tint.hslLightness > 0.55) ? "#1b1b1f" : "#f4eff4"
    color: tint
    Behavior on color { ColorAnimation { duration: Motion.long } }

    Image {
        id: art
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 12 }
        width: height
        source: card.player?.trackArtUrl ?? ""
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.width: 0 }
    }
    Column {
        anchors { left: art.right; leftMargin: 16; right: parent.right; rightMargin: 16; top: parent.top; topMargin: 16 }
        spacing: 2
        Text { width: parent.width; text: card.player?.trackTitle ?? ""; color: card.fg; elide: Text.ElideRight; font { family: "Roboto Flex"; pixelSize: 16; weight: Font.DemiBold } }
        Text { width: parent.width; text: card.player?.trackArtist ?? ""; color: card.fg; opacity: 0.75; elide: Text.ElideRight; font { family: "Roboto Flex"; pixelSize: 13 } }
    }
    Row {
        anchors { left: art.right; leftMargin: 10; bottom: parent.bottom; bottomMargin: 12 }
        spacing: 4
        Repeater {
            model: [
                { icon: "skip_previous", act: () => card.player.previous() },
                { icon: card.player?.isPlaying ? "pause" : "play_arrow", act: () => card.player.togglePlaying(), main: true },
                { icon: "skip_next", act: () => card.player.next() }
            ]
            Rectangle {
                required property var modelData
                width: modelData.main ? 56 : 40; height: 40
                radius: modelData.main ? 14 : 20
                color: modelData.main ? card.artColor : "transparent"
                Text { anchors.centerIn: parent; text: modelData.icon; color: modelData.main ? (card.artColor.hslLightness > 0.55 ? "#1b1b1f" : "#ffffff") : card.fg; font { family: "Material Symbols Rounded"; pixelSize: 24 } }
                MouseArea { anchors.fill: parent; onClicked: parent.modelData.act() }
            }
        }
    }
}
