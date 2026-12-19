import QtQuick
import Quickshell

QtObject {
    property string selected: "all"
    property string search: ""
    readonly property var entries: DesktopEntries.applications.values.filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    // An application can belong to several freedesktop categories.
    readonly property var groups: [
        ["all", "All apps", "Все приложения", []],
        ["dev", "Development", "Разработка", ["Development", "IDE"]],
        ["web", "Internet", "Интернет", ["Network", "WebBrowser"]],
        ["chat", "Communication", "Общение", ["Chat", "InstantMessaging", "Email", "VideoConference", "Telephony"]],
        ["office", "Office", "Офис", ["Office"]],
        ["media", "Media", "Мультимедиа", ["AudioVideo", "Audio", "Video"]],
        ["graphics", "Graphics", "Графика", ["Graphics"]],
        ["games", "Games", "Игры", ["Game"]],
        ["study", "Education", "Образование", ["Education", "Science"]],
        ["tools", "Utilities", "Утилиты", ["Utility", "FileManager", "TextEditor"]],
        ["system", "System", "Система", ["System", "Settings"]],
        ["other", "Other", "Прочее", []]
    ]
    readonly property var sections: groups.map(group => {
        const apps = entries.filter(app => {
            if (group[0] === "all") return true
            const tags = app.categories || []
            if (group[0] === "other")
                return !groups.some(g => g[3].some(tag => tags.includes(tag)))
            return group[3].some(tag => tags.includes(tag))
        })
        return {key: group[0], title: Language.pick(group[1], group[2]), apps: apps}
    }).filter(g => g.key === "all" || g.apps.length > 0)
    readonly property var current: sections.find(g => g.key === selected) || sections[0]
    readonly property var results: {
        const key = search.trim().toLowerCase()
        if (!key) return current.apps
        return current.apps.filter(a => [a.name, a.genericName, a.id, ...(a.keywords || [])]
            .join(" ").toLowerCase().includes(key))
            .sort((a,b) => Number(b.name.toLowerCase().startsWith(key)) -
                Number(a.name.toLowerCase().startsWith(key)))
    }
}
