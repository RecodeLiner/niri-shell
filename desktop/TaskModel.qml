import QtQuick
import Quickshell

QtObject {
    required property var allWindows
    required property var workspaceId
    readonly property var windows: allWindows.filter(w => w.workspace_id === workspaceId)

    // Keep the order across workspaces, but forget windows that no longer exist.
    onAllWindowsChanged: {
        if (!windowOrder.length) return
        const live = new Set(allWindows.map(w => w.id))
        const next = windowOrder.filter(id => live.has(id))
        if (next.length !== windowOrder.length) windowOrder = next
    }

    property var windowOrder: []

    function moveWindow(from, to) {
        const ids = items.map(item => item.win.id)
        const source = ids.indexOf(from), destination = ids.indexOf(to)
        if (source < 0 || destination < 0 || source === destination) return
        ids.splice(source, 1)
        ids.splice(destination, 0, from)
        windowOrder = windowOrder.filter(id => !ids.includes(id)).concat(ids)
    }

    function lookup(appId) {
        if (!appId) return null
        const key = appId.toLowerCase()
        const entries = DesktopEntries.applications.values
        const app = entries.find(a => a.id.toLowerCase() === key)
            || entries.find(a => a.startupClass && a.startupClass.toLowerCase() === key)
            || DesktopEntries.heuristicLookup(appId)
        return app && !app.noDisplay ? app : null
    }

    readonly property var items: {
        const entries = windows.map(win => ({win, app: lookup(win.app_id)}))
        const order = new Map(windowOrder.map((id, i) => [id, i]))
        return entries.sort((a, b) => (order.get(a.win.id) ?? order.size) - (order.get(b.win.id) ?? order.size))
    }
}
