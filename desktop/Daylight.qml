import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: cycle
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date
    property string zone: ""
    readonly property var location: coordinates(zone, zones.text())
    readonly property bool dark: isDark(now, location)

    // NixOS links /etc/localtime into tzdata. Recheck on timezone changes.
    FileView { id: zones; path: "/etc/zoneinfo/zone.tab" }
    Process {
        id: localtime
        command: ["readlink", "-f", "/etc/localtime"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: cycle.zone = text.trim().split("/zoneinfo/").pop()
        }
    }
    // Qt reevaluates the local zone when the clock ticks, including after resume.
    readonly property string zoneLabel: Qt.formatDateTime(now, "tttt")
    onZoneLabelChanged: if (localtime && !localtime.running) localtime.running = true

    function degrees(value, digits) {
        const d = Number(value.slice(1, digits + 1))
        const m = Number(value.slice(digits + 1, digits + 3))
        const s = Number(value.slice(digits + 3))
        return (value[0] === "-" ? -1 : 1) * (d + m / 60 + s / 3600)
    }
    function coordinates(name, table) {
        if (!name || !table) return null
        for (const line of table.split("\n")) {
            const fields = line.split("\t")
            if (fields[2] !== name) continue
            const parts = fields[1].match(/^([+-]\d{4}(?:\d{2})?)([+-]\d{5}(?:\d{2})?)$/)
            if (parts) return { lat: degrees(parts[1], 2), lon: degrees(parts[2], 3) }
        }
        return null
    }
    function isDark(date, point) {
        if (!point) return Qt.styleHints.colorScheme !== Qt.ColorScheme.Light
        // NOAA fractional-year approximation. UTC avoids DST discontinuities.
        const year = date.getUTCFullYear()
        const start = Date.UTC(year, 0, 1)
        const g = 2 * Math.PI * (date.getTime() - start - 43200000)
                  / (Date.UTC(year + 1, 0, 1) - start)
        const eq = 229.18 * (0.000075 + 0.001868*Math.cos(g) - 0.032077*Math.sin(g)
                   - 0.014615*Math.cos(2*g) - 0.040849*Math.sin(2*g))
        const dec = 0.006918 - 0.399912*Math.cos(g) + 0.070257*Math.sin(g)
                    - 0.006758*Math.cos(2*g) + 0.000907*Math.sin(2*g)
                    - 0.002697*Math.cos(3*g) + 0.00148*Math.sin(3*g)
        const rad = Math.PI / 180
        const lat = point.lat * rad
        const minutes = date.getUTCHours() * 60 + date.getUTCMinutes()
        const hour = ((minutes + eq) / 4 + point.lon - 180) * rad
        return Math.sin(lat)*Math.sin(dec) + Math.cos(lat)*Math.cos(dec)*Math.cos(hour)
               < Math.sin(-0.833 * rad)
    }
}
