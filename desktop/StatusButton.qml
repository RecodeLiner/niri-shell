pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Rectangle {
    id: controls
    required property var colors
    required property bool expanded
    required property bool keepAwake
    required property bool showTitle
    signal hintRequested(bool active)
    signal togglePanel()
    signal toggleAwake()
    signal cycleProfile()

    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var battery: UPower.displayDevice
    readonly property string title: Language.textFor("bar", "controls")
    readonly property string hint: overBattery
        ? (controls.keepAwake ? Language.textFor("bar", "keepAwakeOn") : Language.textFor("bar", "keepAwakeOff"))
            + Language.textFor("bar", "toggleHint")
        : Language.textFor("bar", "volumeHint")
    readonly property bool overBattery: batteryIcon.visible && controlHit.mouseX >= status.x + batteryIcon.x
        && controlHit.mouseX < status.x + split.x
    implicitWidth: status.implicitWidth + 20
    implicitHeight: 30
    radius: 15
    color: expanded || controlHit.containsMouse
        ? Qt.tint(controls.colors.raised, Qt.alpha(controls.colors.accent, 0.18)) : controls.colors.raised
    border.color: Qt.alpha(controls.colors.accent, expanded || controlHit.containsMouse ? 0.7 : 0.32)
    Accessible.role: Accessible.Button
    Accessible.name: hint
    Accessible.onPressAction: controls.togglePanel()

    component StatusIcon: Image {
        width: 16
        height: 16
        sourceSize.width: width * Screen.devicePixelRatio
        sourceSize.height: height * Screen.devicePixelRatio
        fillMode: Image.PreserveAspectFit
        anchors.verticalCenter: parent.verticalCenter
    }
    component StatusText: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: 13
        font.weight: Font.Medium
        color: controls.colors.ink
    }
    Row {
        id: status
        anchors.centerIn: parent
        spacing: 5
        StatusIcon {
            source: Quickshell.iconPath(!controls.audio || controls.audio.muted ? "audio-volume-muted"
                : controls.audio.volume < 0.35 ? "audio-volume-low"
                : controls.audio.volume < 0.7 ? "audio-volume-medium" : "audio-volume-high")
        }
        StatusText {
            visible: !!controls.audio && !controls.audio.muted
            text: Math.round((controls.audio?.volume ?? 0) * 100) + "%"
        }
        Item {
            id: batteryIcon
            visible: controls.battery?.isPresent ?? false
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 14
            readonly property real level: Math.min(1, Math.max(0, controls.battery?.percentage ?? 0))
            readonly property color ink: controls.keepAwake ? controls.colors.accent
                : !UPower.onBattery ? controls.colors.good : level < 0.2 ? controls.colors.warning : controls.colors.ink
            Rectangle {
                width: 19
                height: 12
                y: 1
                radius: 3
                color: "transparent"
                border.color: batteryIcon.ink
                Rectangle {
                    visible: !controls.keepAwake
                    x: 2; y: 2; height: 8
                    width: Math.round(15 * batteryIcon.level)
                    color: batteryIcon.ink
                    radius: 1
                }
                Row {
                    visible: controls.keepAwake
                    anchors.centerIn: parent
                    spacing: 3
                    Repeater {
                        model: 2
                        Rectangle { width: 3; height: 7; radius: 1; color: batteryIcon.ink }
                    }
                }
            }
            Rectangle { x: 20; y: 5; width: 2; height: 4; radius: 1; color: batteryIcon.ink }
        }
        StatusText {
            visible: batteryIcon.visible
            text: Math.round((controls.battery?.percentage ?? 0) * 100) + "%"
            color: UPower.onBattery && controls.battery?.percentage < 0.2 ? controls.colors.warning : controls.colors.ink
        }
        Rectangle {
            id: split
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 14
            color: Qt.alpha(controls.colors.muted, 0.45)
        }
        StatusText {
            visible: controls.showTitle
            text: controls.title
            color: controls.colors.accent
        }
        StatusIcon {
            source: Quickshell.iconPath(controls.expanded ? "go-down" : "go-up")
        }
    }
    MouseArea {
        id: controlHit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onContainsMouseChanged: controls.hintRequested(containsMouse)
        onPressed: controls.hintRequested(false)
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) controls.togglePanel()
            else if (mouse.button === Qt.MiddleButton) {
                if (controls.overBattery) controls.toggleAwake()
            } else if (controls.overBattery) controls.cycleProfile()
            else if (controls.audio) controls.audio.muted = !controls.audio.muted
        }
        onWheel: event => {
            if (controls.audio) controls.audio.volume = Math.max(0, Math.min(1, controls.audio.volume + Math.sign(event.angleDelta.y) * 0.05))
        }
    }
}
