pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Flickable {
    id: strip
    required property var colors
    required property var wm
    required property string outputName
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
        allWindows: strip.wm.windows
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
        readonly property int buttonWidth: 34
        Binding on entries {
            when: !tasks.pressedTask && !strip.wm.draggedWindow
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
                readonly property var win: tasks.entries[index] ?? null
                readonly property string appId: win?.app_id ?? ""
                readonly property var app: taskModel.lookup(appId)
                colors: strip.colors
                icon: Quickshell.iconPath(app?.icon || "application-x-executable", "application-x-executable")
                width: tasks.buttonWidth
                height: 28
                draggable: Quickshell.screens.length > 1
                Drag.dragType: Drag.Automatic
                Drag.mimeData: ({ "application/x-niri-shell-task": "move" })
                Drag.supportedActions: Qt.MoveAction
                Drag.proposedAction: Qt.MoveAction
                Drag.imageSource: task.icon
                Drag.hotSpot: Qt.point(8, 8)
                onDragging: {
                    if (!win || strip.wm.draggedWindow) return
                    strip.wm.draggedWindow = {id: win.id, workspace: win.workspace_id, output: strip.outputName}
                    task.Drag.active = true
                }
                Drag.onDragFinished: strip.wm.draggedWindow = null
                opacity: win && strip.wm.draggedWindow?.id === win.id ? 0.5 : 1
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
                    width: task.win?.is_focused ? 18 : task.win?.is_urgent ? 12 : 6
                    height: 3
                    radius: 2
                    color: task.win?.is_urgent ? strip.colors.warning
                        : task.win?.is_focused ? strip.colors.accent : strip.colors.muted
                }
            }
        }
    }
}
