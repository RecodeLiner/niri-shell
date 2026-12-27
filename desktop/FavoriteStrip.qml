pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell

ListView {
    id: favorites
    required property var colors
    required property var launchers
    signal launch(var app)
    signal menuRequested(var app, Item area, var mouse)

    orientation: ListView.Horizontal
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    model: favorites.launchers.apps
    readonly property real cellWidth: Math.min(116, Math.max(80, width / Math.max(1, count)))
    readonly property string hoveredName: itemAtIndex(hoveredIndex)?.modelData.name ?? ""
    property int hoveredIndex: -1
    property int dragIndex: -1
    onModelChanged: hoveredIndex = -1
    onVisibleChanged: if (!visible) hoveredIndex = -1
    property real pointerX: 0
    readonly property int destination: Math.max(0, Math.min(count - 1,
        Math.floor((contentX + pointerX) / cellWidth)))
    Timer {
        interval: 30
        repeat: true
        running: favorites.dragIndex >= 0 && (favorites.pointerX < 24 || favorites.pointerX > favorites.width - 24)
        onTriggered: favorites.scrollBy(favorites.pointerX < 24 ? -10 : 10)
    }
    function scrollBy(delta) {
        contentX = Math.max(0, Math.min(Math.max(0, contentWidth - width), contentX + delta))
    }
    ScrollBar.horizontal: ScrollBar { palette: favorites.colors.controls }
    delegate: Item {
        id: favorite
        required property var modelData
        required property int index
        width: favorites.cellWidth
        opacity: favorites.dragIndex === index ? 0.5 : 1
        height: 60
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 3
            anchors.rightMargin: 3
            radius: 16
            color: favorites.colors.raised
            opacity: favoriteHit.containsMouse ? 1 : 0.6
            border.width: favorites.dragIndex >= 0 && favorites.destination === favorite.index ? 2 : 0
            border.color: favorites.colors.accent
        }
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 5
            width: 28
            height: 28
            sourceSize.width: width * Screen.devicePixelRatio
            sourceSize.height: height * Screen.devicePixelRatio
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            source: Quickshell.iconPath(favorite.modelData.icon, "application-x-executable")
        }
        Text {
            y: 37
            width: parent.width - 14
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: favorite.modelData.name
            textFormat: Text.PlainText
            font.pixelSize: 12
            color: favorites.colors.ink
            elide: Text.ElideRight
        }
        MouseArea {
            id: favoriteHit
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            preventStealing: true
            onEntered: favorites.hoveredIndex = favorite.index
            onExited: if (favorites.hoveredIndex === favorite.index) favorites.hoveredIndex = -1
            property real startX: 0
            property bool moved: false
            cursorShape: moved && pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            onPressed: mouse => {
                moved = false
                startX = mapToItem(favorites, mouse.x, mouse.y).x
            }
            onPositionChanged: mouse => {
                if (!(pressedButtons & Qt.LeftButton)) return
                const x = mapToItem(favorites, mouse.x, mouse.y).x
                if (!moved && Math.abs(x - startX) < Qt.styleHints.startDragDistance) return
                moved = true
                favorites.pointerX = x
                favorites.dragIndex = favorite.index
            }
            onCanceled: favorites.dragIndex = -1
            onReleased: mouse => {
                if (!moved) return
                const target = favorites.model[favorites.destination]
                favorites.dragIndex = -1
                if (target && mouse.y >= 0 && mouse.y < height)
                    favorites.launchers.move(favorite.modelData.id, target.id)
            }
            onClicked: mouse => {
                if (moved) return
                if (mouse.button === Qt.RightButton) favorites.menuRequested(favorite.modelData, favoriteHit, mouse)
                else favorites.launch(favorite.modelData)
            }
        }
    }
    WheelHandler {
        orientation: Qt.Vertical
        onWheel: event => favorites.scrollBy(-event.angleDelta.y)
    }
}
