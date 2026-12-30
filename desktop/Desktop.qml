import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: desktop
    ScreenshotAnnotation { id: annotation }
    property var spaces: []
    property var windows: []
    property int language: 0
    readonly property CapsIndicator caps: CapsIndicator {}
    IpcHandler {
        target: "keyboard"
        function refreshCaps(): void { desktop.caps.refresh() }
    }
    readonly property string output: spaces.find(s => s.is_focused)?.output ?? ""
    // Keep the window ID local. A drop must never run a command supplied by another client.
    property var draggedWindow: null
    function moveDraggedWindow(destination) {
        const drag = draggedWindow
        if (!drag || drag.output === destination || !spaces.some(s => s.output === destination)) return false
        if (!windows.some(w => w.id === drag.id && w.workspace_id === drag.workspace)) return false
        draggedWindow = null
        action("move-window-to-monitor", "--id", String(drag.id), destination)
        return true
    }
    function handle(e) {
        if (e.ScreenshotCaptured?.path) annotation.captured(e.ScreenshotCaptured.path)
        if (e.WorkspacesChanged) spaces = e.WorkspacesChanged.workspaces
        if (e.WorkspaceUrgencyChanged) {
            const change = e.WorkspaceUrgencyChanged
            spaces = spaces.map(s => s.id === change.id ? Object.assign({}, s, {is_urgent: change.urgent}) : s)
        }
        if (e.WorkspaceActivated) {
            const a = e.WorkspaceActivated
            const target = spaces.find(s => s.id === a.id)
            if (target) spaces = spaces.map(s => Object.assign({}, s, {
                is_active: s.output === target.output ? s.id === a.id : s.is_active,
                is_focused: a.focused ? s.id === a.id : s.is_focused
            }))
        }
        if (e.WindowsChanged) windows = e.WindowsChanged.windows
        if (e.WindowUrgencyChanged) {
            const change = e.WindowUrgencyChanged
            windows = windows.map(w => w.id === change.id ? Object.assign({}, w, {is_urgent: change.urgent}) : w)
        }
        if (e.WindowOpenedOrChanged) {
            const w = e.WindowOpenedOrChanged.window
            windows = windows.some(v => v.id === w.id) ? windows.map(v => v.id === w.id ? w : v) : windows.concat([w])
        }
        if (e.WindowLayoutsChanged) {
            const changes = new Map(e.WindowLayoutsChanged.changes)
            windows = windows.map(w => changes.has(w.id)
                ? Object.assign({}, w, {layout: changes.get(w.id)}) : w)
        }
        if (e.WindowClosed) windows = windows.filter(w => w.id !== e.WindowClosed.id)
        if (e.WindowFocusChanged) windows = windows.map(w => Object.assign({}, w, {is_focused: w.id === e.WindowFocusChanged.id}))
    }
    NiriEvents {
        onEventReceived: event => desktop.handle(event)
        onLayoutReceived: index => {
            desktop.language = index
            desktop.caps.refresh()
        }
    }
    function action(...args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args))
    }
    // Focus the intended output before using its local workspace number.
    property string nextWorkspace: ""
    Process {
        id: focusOutput
        onExited: code => { if (code === 0) desktop.action("focus-workspace", desktop.nextWorkspace) }
    }
    function select(space) {
        if (space.output === output) action("focus-workspace", String(space.idx))
        else {
            nextWorkspace = String(space.idx)
            focusOutput.exec(["niri", "msg", "action", "focus-monitor", space.output])
        }
    }
}
