import QtQuick

QtObject {
    id: theme
    readonly property Daylight daylight: Daylight {}
    property string mode: "auto"
    property string schedule: ""
    property string coordinates: ""
    readonly property bool dark: resolveDark(daylight.now)
    readonly property string publicMode: mode === "auto" ? "auto" : dark ? "dark" : "light"

    function minutes(value) {
        if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(value)) return -1
        return Number(value.slice(0, 2)) * 60 + Number(value.slice(3))
    }
    function point(value) {
        const parts = value.split(";")
        if (parts.length !== 2 || !parts.every(v => /^[+-]?\d+(?:[.,]\d+)?$/.test(v))) return null
        const lat = Number(parts[0].replace(",", "."))
        const lon = Number(parts[1].replace(",", "."))
        return Math.abs(lat) <= 90 && Math.abs(lon) <= 180 ? { lat, lon } : null
    }
    function resolveDark(date) {
        if (mode === "light" || mode === "dark") return mode === "dark"
        if (mode === "schedule") {
            const times = schedule.split(";")
            const light = minutes(times[0]), night = minutes(times[1])
            const now = date.getHours() * 60 + date.getMinutes()
            if (light >= 0 && night >= 0 && light !== night)
                return light < night ? now < light || now >= night : now >= night && now < light
        }
        if (mode === "coordinates") {
            const custom = point(coordinates)
            if (custom) return daylight.isDark(date, custom)
        }
        return daylight.dark
    }
    readonly property Palette controls: Palette {
        window: theme.surface
        windowText: theme.ink
        base: theme.surface
        alternateBase: theme.raised
        text: theme.ink
        placeholderText: theme.muted
        button: theme.raised
        buttonText: theme.ink
        toolTipBase: theme.raised
        toolTipText: theme.ink
        highlight: theme.accent
        highlightedText: theme.surface
        accent: theme.accent
        mid: theme.muted
        light: theme.raised
        dark: theme.surface
    }
    readonly property color surface: dark ? "#151b2c" : "#f2f5fb"
    property int transparency: 0
    property int panelRadius: 16
    readonly property color surfaceBackground: Qt.alpha(surface, 1 - transparency / 100)
    readonly property color raised: dark ? "#29334d" : "#dfe8f4"
    // Mid-tone backing keeps both black and white tray glyphs legible.
    readonly property color traySurface: dark ? surface : "#707780"
    readonly property color ink: dark ? "#e4ecfa" : "#18283e"
    readonly property color muted: dark ? "#afbed4" : "#4b607d"
    property string accentSource: ""
    readonly property color accent: accentSource ? readableAccent(accentSource) : dark ? "#94c8ff" : "#165caa"

    function linear(channel) {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
    }
    function luminance(color) {
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
    }
    function readableAccent(source) {
        const color = Qt.color(source)
        const background = luminance(raised)
        const target = dark ? 1 : 0
        for (let step = 0; step <= 20; step++) {
            const amount = step / 20
            const candidate = Qt.rgba(color.r + (target - color.r) * amount,
                                      color.g + (target - color.g) * amount,
                                      color.b + (target - color.b) * amount, 1)
            const value = luminance(candidate)
            if ((dark ? (value + 0.05) / (background + 0.05)
                      : (background + 0.05) / (value + 0.05)) >= 4.5)
                return candidate
        }
        return dark ? "#ffffff" : "#000000"
    }
    readonly property color good: dark ? "#7eddbb" : "#007452"
    readonly property color warning: dark ? "#ffac98" : "#aa3121"
}
