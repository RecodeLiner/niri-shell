import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: appearance
    property string pendingImage: ""
    readonly property bool busy: pendingImage !== ""
    readonly property string wallpaper: store.data.wallpaper || ""
    readonly property string automatic: store.data.automatic || ""
    readonly property string manual: store.data.manual || ""
    readonly property string accent: manual || automatic

    readonly property string themeMode: store.data.themeMode || "auto"
    readonly property string schedule: store.data.schedule || ""
    readonly property string coordinates: store.data.coordinates || ""
    function setThemeMode(mode, value = "") {
        store.save(wallpaper, automatic, manual, mode, value)
    }

    readonly property int maxTransparency: 40
    readonly property int maxRadius: 24
    // Preview changes immediately, write once when the slider is released.
    property int transparency: store.data.transparency ?? 0
    property int panelRadius: store.data.panelRadius ?? 16
    function saveStyle() { store.save(wallpaper, automatic, manual) }
    function resetStyle() {
        transparency = 0
        panelRadius = 16
        saveStyle()
    }

    function finishSample(source, color) {
        if (source !== pendingImage) return
        pendingImage = ""
        if (color !== null) {
            store.save(source, color, manual)
        } else {
            Quickshell.execDetached(["notify-send", "Quickshell",
                Language.pick("Could not read the wallpaper", "Не удалось прочитать обои")])
        }
    }

    function clearWallpaper() { store.save("", "", manual) }
    function setManual(value) {
        if (value === "" || /^#[0-9a-f]{6}$/i.test(value))
            store.save(wallpaper, automatic, value)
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
            try {
                const value = JSON.parse(text() || "{}")
                const validColor = color => typeof color === "string" && /^#[0-9a-f]{6}$/i.test(color)
                const bounded = (n, max, fallback) => Number.isInteger(n) ? Math.min(max, Math.max(0, n)) : fallback
                return {
                    themeMode: ["light", "dark", "schedule", "coordinates"].includes(value?.themeMode) ? value.themeMode : "auto",
                    schedule: typeof value?.schedule === "string" ? value.schedule : "",
                    coordinates: typeof value?.coordinates === "string" ? value.coordinates : "",
                    transparency: bounded(value?.transparency, appearance.maxTransparency, 0),
                    panelRadius: bounded(value?.panelRadius, appearance.maxRadius, 16),
                    wallpaper: typeof value?.wallpaper === "string" && value.wallpaper.startsWith("file:///")
                        ? value.wallpaper : "",
                    automatic: validColor(value?.automatic) ? value.automatic : "",
                    manual: validColor(value?.manual) ? value.manual : ""
                }
            } catch (error) {
                console.warn("Invalid appearance settings", error)
                return {}
            }
        }
        function save(wallpaper, automatic, manual, mode = appearance.themeMode, value = "") {
            setText(JSON.stringify({
                wallpaper, automatic, manual, themeMode: mode,
                schedule: mode === "schedule" && value ? value : appearance.schedule,
                coordinates: mode === "coordinates" && value ? value : appearance.coordinates,
                transparency: appearance.transparency,
                panelRadius: appearance.panelRadius
            }) + "\n")
        }
        onSaveFailed: Quickshell.execDetached(["notify-send", "Quickshell",
            Language.pick("Could not save appearance settings", "Не удалось сохранить внешний вид")])
    }
}
