import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: appearance
    required property bool dark
    readonly property string activeMode: dark ? "dark" : "light"
    readonly property var wallpapers: store.data.wallpapers
    readonly property string manual: store.data.manual || ""
    readonly property string accent: manual || wallpapers[activeMode].automatic
    property string pendingImage: ""
    property string pendingMode: ""
    readonly property bool busy: pendingImage !== ""

    function defaultImage(mode) {
        return Qt.resolvedUrl(mode === "light" ? "mountains-light.svg" : "mountains.svg")
    }
    function chooseWallpaper(mode, source) {
        pendingMode = mode
        pendingImage = source
    }
    function setWallpaper(mode, source = "", automatic = "") {
        const next = Object.assign({}, wallpapers)
        next[mode] = { source, automatic }
        store.save({ wallpapers: next })
    }

    readonly property string themeMode: store.data.themeMode || "auto"
    readonly property string schedule: store.data.schedule || ""
    readonly property string coordinates: store.data.coordinates || ""
    function setThemeMode(mode, value = "") {
        store.save({
            themeMode: mode,
            schedule: mode === "schedule" && value ? value : schedule,
            coordinates: mode === "coordinates" && value ? value : coordinates
        })
    }

    readonly property int maxTransparency: 40
    readonly property int maxRadius: 24
    // Preview changes immediately, write once when the slider is released.
    property int transparency: store.data.transparency ?? 0
    property int panelRadius: store.data.panelRadius ?? 16
    function saveStyle() { store.save() }
    function resetStyle() {
        transparency = 0
        panelRadius = 16
        saveStyle()
    }

    function finishSample(source, color) {
        if (source !== pendingImage) return
        pendingImage = ""
        if (color !== null) {
            setWallpaper(pendingMode, source, color)
        } else {
            Quickshell.execDetached(["notify-send", "Quickshell",
                Language.textFor("appearance", "readWallpaperFailed")])
        }
    }

    function setManual(value) {
        if (value === "" || /^#[0-9a-f]{6}$/i.test(value))
            store.save({ manual: value })
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
            + "/quickshell/niri/appearance.json"
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        readonly property var data: {
            let value = {}
            try {
                value = JSON.parse(text() || "{}") || {}
            } catch (error) {
                console.warn("Invalid appearance settings", error)
            }
            const color = v => typeof v === "string" && /^#[0-9a-f]{6}$/i.test(v) ? v : ""
            const bounded = (n, max, fallback) => Number.isInteger(n) ? Math.min(max, Math.max(0, n)) : fallback
            // The old single wallpaper remains in both slots until changed.
            const readSlot = mode => {
                const slot = value.wallpapers?.[mode]
                const source = slot ? slot.source : value.wallpaper
                return typeof source === "string" && source.startsWith("file:///")
                    ? { source, automatic: color(slot ? slot.automatic : value.automatic) }
                    : { source: "", automatic: "" }
            }
            return {
                themeMode: ["light", "dark", "schedule", "coordinates"].includes(value.themeMode) ? value.themeMode : "auto",
                schedule: typeof value.schedule === "string" ? value.schedule : "",
                coordinates: typeof value.coordinates === "string" ? value.coordinates : "",
                transparency: bounded(value.transparency, appearance.maxTransparency, 0),
                panelRadius: bounded(value.panelRadius, appearance.maxRadius, 16),
                wallpapers: { light: readSlot("light"), dark: readSlot("dark") },
                manual: color(value.manual)
            }
        }
        function save(changes = {}) {
            setText(JSON.stringify(Object.assign({}, data, {
                transparency: appearance.transparency,
                panelRadius: appearance.panelRadius
            }, changes)) + "\n")
        }
        onSaveFailed: Quickshell.execDetached(["notify-send", "Quickshell",
            Language.textFor("appearance", "saveSettingsFailed")])
    }
}
