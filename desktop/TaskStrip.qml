pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Flickable {
    id: strip
    required property var colors
    required property var windows
    required property var workspaceId
    readonly property bool interacting: taskHover.hovered || !!tasks.pressedTask
    signal hintRequested(Item task, bool active)
    signal focusWindow(var windowId)
    signal newWindow(var app)
    signal menuRequested(Item task, var app, var win)

    clip: true
    contentWidth: tasks.implicitWidth
    contentHeight: 28
    boundsBehavior: Flickable.StopAtBounds
    TaskModel {
        id: taskModel
        allWindows: strip.windows
        workspaceId: strip.workspaceId
    }
    function scrollBy(delta) {
        contentX = Math.max(0, Math.min(Math.max(0, contentWidth - width), contentX - delta))
    }
    onContentWidthChanged: scrollBy(0)
    onWidthChanged: scrollBy(0)
    Row {
        id: tasks
        HoverHandler { id: taskHover }
        // Reuse buttons on focus changes. Freeze their targets until the click finishes.
        property Chip pressedTask: null
        property var entries: []
        property int dragIndex: -1
        property real pointerX: 0
        readonly property int destination: {
            if (dragIndex < 0) return -1
            const i = Math.floor((strip.contentX + pointerX) / (buttonWidth + spacing))
            return Math.max(0, Math.min(i, entries.length - 1))
        }
        readonly property int buttonWidth: 34
        Timer {
            running: tasks.dragIndex >= 0 && (tasks.pointerX < 20 || tasks.pointerX > strip.width - 20)
            repeat: true
            interval: 35
            onTriggered: strip.scrollBy(tasks.pointerX < 20 ? 10 : -10)
        }
        function finishDrag(inside) {
            const from = dragIndex, to = destination
            dragIndex = -1
            if (!inside || from < 0 || from === to || pointerX < 0 || pointerX > strip.width) return
            taskModel.moveWindow(entries[from].win.id, entries[to].win.id)
        }
        Binding on entries {
            when: !tasks.pressedTask
            value: taskModel.items
            restoreMode: Binding.RestoreNone
        }
        function resumeUpdates() {
            if (!pressedTask?.pressed) pressedTask = null
        }
        spacing: 3
        Repeater {
            model: tasks.entries.length
            delegate: Chip {
                id: task
                required property int index
                readonly property var modelData: tasks.entries[index] ?? {}
                readonly property var app: modelData.app
                readonly property var win: modelData.win
                colors: strip.colors
                icon: Quickshell.iconPath(app?.icon || "application-x-executable", "application-x-executable")
                width: tasks.buttonWidth
                height: 28
                draggable: true
                onDragging: x => {
                    tasks.pointerX = mapToItem(strip, x, 0).x
                    tasks.dragIndex = index
                }
                onDropped: inside => tasks.finishDrag(inside)
                opacity: tasks.dragIndex === index ? 0.5 : 1
                border.width: tasks.destination === index ? 2 : 0
                border.color: colors.accent
                Accessible.role: Accessible.Button
                readonly property string hint: win?.title || app?.name || win?.app_id || ""
                Accessible.name: hint
                onHoveredChanged: strip.hintRequested(task, hovered)
                readonly property var windowId: win?.id
                onWindowIdChanged: if (hovered) strip.hintRequested(task, true)
                color: pressed ? Qt.alpha(colors.accent, 0.25)
                    : hovered ? colors.raised
                    : win?.is_focused ? Qt.alpha(colors.accent, 0.14) : "transparent"
                onPressedChanged: {
                    if (pressed) tasks.pressedTask = task
                    else Qt.callLater(tasks.resumeUpdates)
                }
                onClicked: modifiers => {
                    if (app && (modifiers & Qt.ShiftModifier)) strip.newWindow(app)
                    else if (win) strip.focusWindow(win.id)
                }
                onRightClicked: strip.menuRequested(task, app, win)
                onScrolled: delta => strip.scrollBy(delta)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    visible: !!task.win
                    width: task.win?.is_focused ? 18 : 6
                    height: 3
                    radius: 2
                    color: task.win?.is_focused ? strip.colors.accent : strip.colors.muted
                }
            }
        }
    }
}
