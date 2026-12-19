import QtQuick
import QtQuick.Layouts
import Quickshell

RowLayout {
    id: media
    required property var player
    required property var colors
    spacing: 4

    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 2
        Text {
            Layout.fillWidth: true
            text: media.player?.trackTitle || media.player?.identity || ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: media.colors.ink
            font.weight: Font.DemiBold
            font.pixelSize: 13
        }
        Text {
            Layout.fillWidth: true
            text: [media.player?.trackArtist, media.player?.trackTitle ? media.player?.identity : ""]
                .filter(Boolean).join(" · ")
            visible: !!text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: media.colors.muted
            font.pixelSize: 12
        }
    }
    component Transport: Chip {
        colors: media.colors
        iconTint: selected ? colors.surface : colors.ink
        iconSize: 18
        opacity: enabled ? 1 : 0.4
        Layout.preferredHeight: 34
        Accessible.role: Accessible.Button
    }
    Transport {
        icon: Quickshell.iconPath("media-skip-backward")
        Accessible.name: Language.pick("Previous track", "Предыдущий трек")
        enabled: media.player?.canGoPrevious ?? false
        onClicked: media.player.previous()
    }
    Transport {
        selected: true
        icon: Quickshell.iconPath(media.player?.isPlaying ? "media-playback-pause" : "media-playback-start")
        Accessible.name: media.player?.isPlaying ? Language.pick("Pause", "Пауза") : Language.pick("Play", "Воспроизвести")
        enabled: media.player?.canTogglePlaying ?? false
        onClicked: media.player.togglePlaying()
    }
    Transport {
        icon: Quickshell.iconPath("media-skip-forward")
        Accessible.name: Language.pick("Next track", "Следующий трек")
        enabled: media.player?.canGoNext ?? false
        onClicked: media.player.next()
    }
}
