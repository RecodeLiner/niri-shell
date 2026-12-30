import QtQuick
import Quickshell
import Quickshell.Io

FileView {
    property string fileName: "favorites.json"
    property string defaults: "NIRI_FAVORITES"
    property var defaultIds: (Quickshell.env(defaults) || "").split(":").filter(Boolean).map(resolveId)
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
          + "/quickshell/niri/" + fileName
    blockLoading: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onSaveFailed: error => {
        console.warn("Cannot save launchers", path, error)
        Quickshell.execDetached(["notify-send", "Quickshell",
            Language.textFor("favorites", "saveFailed")])
    }

    readonly property string terminalId: Quickshell.env("NIRI_TERMINAL_ID") || ""
    function resolveId(id) {
        return id === "@terminal" && terminalId ? terminalId : id
    }
    function saveIds(items) {
        const saved = items.map(id => id === terminalId ? "@terminal" : id)
        setText(JSON.stringify(saved) + "\n")
    }

    // Only the first edit replaces the defaults. An empty array is intentional.
    readonly property var ids: {
        const data = text()
        if (!data) return defaultIds
        try {
            const saved = JSON.parse(data)
            if (Array.isArray(saved) && saved.every(id => typeof id === "string")) {
                // Preserve custom ordering. Persist migrated IDs only on the next edit.
                const replacements = new Map([
                    ["org.kde.dolphin", "thunar"],
                    ["org.gnome.Nautilus", "thunar"],
                    ["org.kde.konsole", "@terminal"],
                    ["foot", "@terminal"],
                    ["Alacritty", "@terminal"],
                    ["brave-origin", "helium"],
                    ["com.brave.Origin", "helium"],
                    ["systemsettings", "nm-connection-editor"]
                ])
                return Array.from(new Set(saved.map(id => resolveId(replacements.get(id) ?? id))))
            }
        } catch (error) {
            console.warn("Invalid app list", path, error)
        }
        return null
    }
    readonly property var apps: {
        const entries = DesktopEntries.applications.values
        return (ids || []).map(id => entries.find(app => app.id === id))
            .filter(app => app && !app.noDisplay)
    }

    function toggle(id) {
        if (!ids || !id) return
        const next = ids.includes(id) ? ids.filter(item => item !== id) : ids.concat(id)
        saveIds(next)
    }

    function move(id, target) {
        if (!ids || id === target || !ids.includes(id) || !ids.includes(target)) return
        // Keep unavailable apps in the saved list, even when hidden from the row.
        const next = ids.slice()
        next.splice(ids.indexOf(id), 1)
        next.splice(ids.indexOf(target), 0, id)
        saveIds(next)
    }
}
