import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Flickable {
    id: center
    required property var colors
    required property var ui
    required property Brightness brightness
    signal execute(var command)
    signal openNetwork()
    signal openSettings()
    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var mic: Pipewire.defaultAudioSource?.audio ?? null
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var battery: UPower.displayDevice
    contentWidth: width
    contentHeight: groups.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onVisibleChanged: if (visible) contentY = 0
    ScrollBar.vertical: ScrollBar { palette: center.colors.controls }

    component Rule: Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 4
        implicitHeight: 1
        color: Qt.alpha(center.colors.muted, 0.3)
    }
    component Heading: Text {
        Layout.fillWidth: true
        color: center.colors.muted
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
    component Tile: Chip {
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        Layout.preferredWidth: 1
        radius: 12
        colors: center.colors
        opacity: enabled ? 1 : 0.55
        color: selected ? colors.accent : hovered ? Qt.tint(colors.raised, Qt.alpha(colors.accent, 0.16)) : colors.raised
    }
    component LevelSlider: Slider {
        id: level
        Layout.fillWidth: true
        background: Rectangle {
            x: level.leftPadding
            y: (level.height - height) / 2
            width: level.availableWidth
            height: 6
            radius: 3
            color: center.colors.raised
            Rectangle {
                width: parent.width * level.visualPosition
                height: parent.height
                radius: 3
                color: center.colors.accent
            }
        }
        handle: Rectangle {
            implicitWidth: 16
            implicitHeight: 16
            radius: 8
            color: level.enabled ? center.colors.accent : center.colors.muted
            x: level.leftPadding + level.visualPosition * (level.availableWidth - width)
            y: (level.height - height) / 2
        }
    }
    // Subscribe only while this panel is open. Capture and device nodes stay out of the mixer.
    readonly property var playback: visible
        ? Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream) : []
    PwObjectTracker { objects: center.playback }
    readonly property var applications: {
        const groups = new Map()
        for (const stream of playback) {
            if (!stream.ready || !stream.audio) continue
            const props = stream.properties
            const name = props["application.name"] || stream.nickname || stream.description || stream.name
            const key = props["application.id"] || props["application.process.binary"] || name
            if (!groups.has(key)) groups.set(key, {name, channels: []})
            groups.get(key).channels.push(stream.audio)
        }
        return Array.from(groups.values()).sort((a, b) => a.name.localeCompare(b.name))
    }
    component VolumeRow: RowLayout {
        id: row
        required property var channels
        property string application: ""
        readonly property bool muted: channels.length > 0 && channels.every(c => c?.muted)
        readonly property real level: Math.max(0, ...channels.map(c => c?.volume ?? 0))
        readonly property string title: application || Language.textFor("controlCenter", "volume")
        Layout.fillWidth: true
        enabled: channels.length > 0
        function setLevel(value) {
            for (const channel of channels) if (channel) channel.volume = value
        }
        function toggleMute() {
            const mute = !muted
            for (const channel of channels) if (channel) channel.muted = mute
        }
        Chip {
            colors: center.colors
            icon: Quickshell.iconPath(row.muted ? "audio-volume-muted" : "audio-volume-high")
            selected: row.muted
            Accessible.role: Accessible.Button
            Accessible.name: Language.textFor("controlCenter", row.muted ? "unmute" : "mute") + " · " + row.title
            Accessible.onPressAction: row.toggleMute()
            onClicked: row.toggleMute()
        }
        Text {
            visible: !!row.application
            Layout.preferredWidth: Math.min(122, center.width * 0.30)
            color: row.muted ? center.colors.muted : center.colors.ink
            text: row.application
            font.pixelSize: 13
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
        LevelSlider {
            Accessible.name: row.title
            value: row.level
            onMoved: row.setLevel(value)
        }
        Text {
            color: center.colors.ink
            text: row.enabled ? Math.round(row.level * 100) + "%" : "–"
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: 48
        }
    }
    component RadioTile: Rectangle {
        id: radio
        required property string label
        required property string iconName
        required property bool active
        required property bool available
        signal toggle()
        signal configure()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 58
        radius: 14
        color: center.colors.raised
        RowLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 2
            Chip {
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: center.colors
                icon: Quickshell.iconPath(radio.iconName)
                label: radio.label
                onClicked: radio.configure()
            }
            Switch {
                id: toggleSwitch
                indicator: Rectangle {
                    implicitWidth: 38
                    implicitHeight: 22
                    x: toggleSwitch.leftPadding
                    y: (toggleSwitch.height - height) / 2
                    radius: height / 2
                    color: toggleSwitch.checked ? center.colors.accent : Qt.alpha(center.colors.muted, 0.55)
                    Rectangle {
                        width: 16
                        height: 16
                        radius: 8
                        y: 3
                        x: 3 + toggleSwitch.visualPosition * (parent.width - width - 6)
                        color: toggleSwitch.checked ? center.colors.surface : center.colors.ink
                    }
                }
                enabled: radio.available
                checked: radio.active
                Accessible.name: radio.label
                onToggled: radio.toggle()
            }
        }
    }

    ColumnLayout {
        id: groups
        width: center.width - (center.contentHeight > center.height ? 12 : 0)
        spacing: 8
        Heading { text: Language.textFor("controlCenter", "connections") }
        GridLayout {
            Layout.fillWidth: true
            columns: width < 360 ? 1 : 2
            columnSpacing: 8
            rowSpacing: 8
            RadioTile {
                label: "Wi-Fi"
                iconName: "network-wireless"
                active: Networking.wifiEnabled
                available: Networking.wifiHardwareEnabled
                onToggle: Networking.wifiEnabled = !Networking.wifiEnabled
                onConfigure: center.execute(["nm-connection-editor"])
            }
            RadioTile {
                label: "Bluetooth"
                iconName: "preferences-system-bluetooth"
                active: center.adapter?.enabled ?? false
                available: !!center.adapter
                onToggle: if (center.adapter) center.adapter.enabled = !center.adapter.enabled
                onConfigure: center.execute(["blueman-manager"])
            }
            Tile {
                Layout.columnSpan: parent.columns
                icon: Quickshell.iconPath("preferences-system-network")
                label: Language.textFor("settingsWindow", "network")
                onClicked: center.openNetwork()
            }
        }
        Rule {}
        RowLayout {
            visible: brightness.supported
            Layout.preferredHeight: displayLevel.implicitHeight
            Layout.fillWidth: true
            Heading {
                Layout.fillWidth: false
                text: Language.textFor("controlCenter", "brightness")
            }
            LevelSlider {
                id: displayLevel
                Accessible.name: Language.textFor("controlCenter", "displayBrightness") + " · " + center.brightness.outputName
                visible: brightness.available
                from: brightness.internal ? 1 : 0
                to: 100
                stepSize: 1
                value: brightness.percent
                onMoved: brightness.request(Math.round(value))
            }
            Text {
                visible: !brightness.available
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                color: center.colors.muted
                font.pixelSize: 13
                text: brightness.loading ? "…" : Language.textFor("controlCenter",
                    brightness.internal ? "brightnessUnavailable" : "ddcUnavailable")
            }
            Text {
                visible: brightness.available
                Layout.preferredWidth: 48
                horizontalAlignment: Text.AlignRight
                color: center.colors.ink
                text: Math.round(displayLevel.value) + "%"
            }
        }
        Rule { visible: brightness.supported }
        Heading { text: Language.textFor("controlCenter", "sound") }
        VolumeRow { channels: center.sink ? [center.sink] : [] }
        Repeater {
            model: center.applications
            delegate: VolumeRow {
                required property var modelData
                application: modelData.name
                channels: modelData.channels
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Tile {
                enabled: !!center.mic
                selected: center.mic?.muted ?? false
                icon: Quickshell.iconPath(selected ? "microphone-sensitivity-muted" : "audio-input-microphone")
                label: selected ? Language.textFor("controlCenter", "micMuted") : Language.textFor("controlCenter", "microphone")
                onClicked: center.mic.muted = !center.mic.muted
            }
            Tile {
                label: Language.textFor("controlCenter", "mixer")
                icon: Quickshell.iconPath("multimedia-volume-control")
                onClicked: center.execute(["pavucontrol"])
            }
        }
        Repeater {
            model: Mpris.players.values
            delegate: MediaRow {
                required property var modelData
                Layout.fillWidth: true
                player: modelData
                colors: center.colors
            }
        }
        Rule {}
        RowLayout {
            Layout.fillWidth: true
            Heading { text: Language.textFor("controlCenter", "powerProfile") }
            Text {
                visible: center.battery?.isPresent ?? false
                color: center.colors.muted
                font.pixelSize: 13
                text: (UPower.onBattery ? Language.textFor("controlCenter", "battery") : Language.textFor("controlCenter", "pluggedIn"))
                    + "  " + Math.round((center.battery?.percentage ?? 0) * 100) + "%"
            }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: width < 360 ? 1 : center.ui.profiles.length
            columnSpacing: 6
            Repeater {
                model: center.ui.profiles
                delegate: Tile {
                    required property var modelData
                    required property int index
                    label: modelData[1]
                    selected: index === center.ui.profileIndex
                    onClicked: center.ui.setProfile(modelData[0])
                }
            }
        }
        Tile {
            selected: center.ui.doNotDisturb
            label: selected ? Language.textFor("controlCenter", "dndOn")
                            : Language.textFor("controlCenter", "dndOff")
            onClicked: center.ui.toggleDnd()
        }
        Tile {
            selected: center.ui.keepAwake
            label: selected ? Language.textFor("controlCenter", "awakeOn")
                            : Language.textFor("controlCenter", "awakeOff")
            onClicked: center.ui.toggleAwake()
        }
        Rule {}
        Heading { text: Language.textFor("controlCenter", "session") }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Tile {
                label: Language.textFor("controlCenter", "lock")
                icon: Quickshell.iconPath("system-lock-screen")
                onClicked: center.execute(["systemctl", "--user", "start", "niri-lock.service"])
            }
            Tile {
                label: Language.textFor("controlCenter", "logout")
                icon: Quickshell.iconPath("system-log-out")
                onClicked: center.execute(["niri", "msg", "action", "quit"])
            }
        }
        Tile {
            icon: Quickshell.iconPath("preferences-system")
            label: Language.textFor("controlCenter", "settings")
            onClicked: center.openSettings()
        }
    }
}
