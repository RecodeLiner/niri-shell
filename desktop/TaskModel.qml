import QtQuick
import Quickshell

QtObject {
    required property var allWindows
    required property var workspaceId
    readonly property var items: allWindows.filter(w => w.workspace_id === workspaceId).sort(comparePosition)

    function comparePosition(a, b) {
        // Niri supplies [column, row], including off-screen tiles and tabs.
        // Floating windows follow the grid in screen order. Missing geometry goes last.
        const left = a.layout?.pos_in_scrolling_layout
        const right = b.layout?.pos_in_scrolling_layout
        if (!!left !== !!right) return left ? -1 : 1
        const p = left ?? a.layout?.tile_pos_in_workspace_view
        const q = right ?? b.layout?.tile_pos_in_workspace_view
        if (!!p !== !!q) return p ? -1 : 1
        return (p && (p[0] - q[0] || p[1] - q[1])) || a.id - b.id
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
}
