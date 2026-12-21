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
    function handle(e) {
        if (e.ScreenshotCaptured?.path) annotation.captured(e.ScreenshotCaptured.path)
        if (e.WorkspacesChanged) spaces = e.WorkspacesChanged.workspaces
        if (e.WorkspaceActivated) {
            const a = e.WorkspaceActivated
            const target = spaces.find(s => s.id === a.id)
            if (target) spaces = spaces.map(s => Object.assign({}, s, {
                is_active: s.output === target.output ? s.id === a.id : s.is_active,
                is_focused: a.focused ? s.id === a.id : s.is_focused
            }))
        }
        if (e.WindowsChanged) windows = e.WindowsChanged.windows
        if (e.WindowOpenedOrChanged) {
            const w = e.WindowOpenedOrChanged.window
            windows = windows.some(v => v.id === w.id) ? windows.map(v => v.id === w.id ? w : v) : windows.concat([w])
        }
        if (e.WindowClosed) windows = windows.filter(w => w.id !== e.WindowClosed.id)
        if (e.WindowFocusChanged) windows = windows.map(w => Object.assign({}, w, {is_focused: w.id === e.WindowFocusChanged.id}))
        if (e.KeyboardLayoutsChanged || e.KeyboardLayoutSwitched) caps.refresh()
        if (e.KeyboardLayoutsChanged) language = e.KeyboardLayoutsChanged.keyboard_layouts.current_idx
        if (e.KeyboardLayoutSwitched) language = e.KeyboardLayoutSwitched.idx
    }
    Process {
        id: events
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.trim()) desktop.handle(JSON.parse(line))
            }
        }
        onExited: reconnect.restart()
    }
    Timer { id: reconnect; interval: 1500; onTriggered: events.running = true }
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
