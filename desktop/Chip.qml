import QtQuick
import QtQuick.Controls.impl as ControlsImpl

Rectangle {
    id: chip
    required property var colors
    property string label: ""
    property bool centerLabelInk: false
    readonly property bool pressed: hit.pressed
    readonly property bool hovered: hit.containsMouse && !hit.pressed
    property color ink: colors.ink
    property bool selected: false
    property bool alignLeft: false
    property string icon: ""
    property color iconTint: "transparent"
    property int iconSize: 16
    property bool draggable: false
    signal dragging(real x)
    signal dropped(bool inside)
    signal clicked(int modifiers)
    signal rightClicked()
    signal scrolled(int delta)
    implicitHeight: 28
    implicitWidth: Math.max(28, row.implicitWidth + 16)
    radius: 7
    color: selected ? colors.accent : hit.containsMouse ? colors.raised : "transparent"
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: chip.alignLeft ? 10 : (parent.width - width) / 2
        spacing: 6
        ControlsImpl.IconImage {
            color: chip.iconTint
            visible: chip.icon !== ""
            source: chip.icon
            width: chip.iconSize
            height: chip.iconSize
            fillMode: Image.PreserveAspectFit
            sourceSize.width: width * Screen.devicePixelRatio
            sourceSize.height: height * Screen.devicePixelRatio
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: caption
            text: chip.label
            visible: !!text
            textFormat: Text.PlainText
            font.pixelSize: 13
            font.weight: Font.Medium
            color: chip.selected ? chip.colors.surface : chip.ink
            TextMetrics {
                id: metrics
                font: caption.font
                text: chip.centerLabelInk ? caption.text : ""
            }
            // tightBoundingRect is relative to the baseline.
            anchors.verticalCenterOffset: chip.centerLabelInk
                ? height / 2 - baselineOffset - metrics.tightBoundingRect.y - metrics.tightBoundingRect.height / 2 : 0
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property int pressModifiers: 0
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: chip.draggable
        property real startX: 0
        property real startY: 0
        property bool moved: false
        onPressed: event => {
            pressModifiers = event.modifiers
            startX = event.x
            startY = event.y
            moved = false
        }
        onPositionChanged: event => {
            if (!chip.draggable || !(pressedButtons & Qt.LeftButton)) return
            if (!moved && Math.hypot(event.x - startX, event.y - startY) < Qt.styleHints.startDragDistance) return
            moved = true
            chip.dragging(event.x)
        }
        onReleased: event => {
            if (moved) chip.dropped(event.y >= -4 && event.y <= height + 4)
        }
        onCanceled: if (moved) chip.dropped(false)
        onClicked: event => {
            if (moved) return
            if (event.button === Qt.RightButton) chip.rightClicked()
            else chip.clicked(pressModifiers | event.modifiers)
        }
        onWheel: event => chip.scrolled(event.angleDelta.y)
    }
}
