import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: backlight
    required property string outputName
    required property bool opened
    required property MonitorEdid monitors
    readonly property bool internal: /^eDP-\d+$/.test(outputName)
    readonly property bool supported: internal || monitors.external(outputName)
    readonly property bool active: opened || keySession || steps !== 0
    readonly property var endpoint: !active ? null : internal ? "panel" : monitors.resolve(outputName)
    readonly property bool loading: endpoint === null || target !== endpoint || query.running
    readonly property bool available: percent >= 0 && target === endpoint
    property int percent: -1
    property int maximum: 100
    property int pending: -1
    property string target: ""
    property int steps: 0
    property bool keySession: false
    signal feedback(int value)
    signal failed()

    // Keep an outstanding write addressed to its original display on close.
    // Switching focus must never redirect the last position of a drag.
    readonly property var base: target === "panel"
        ? ["brightnessctl", "-m", "-d", "amdgpu_bl*"]
        : ["timeout", "-k", "1s", "6s", "ddcutil", "--noconfig", "--edid", target]

    onEndpointChanged: Qt.callLater(refresh)
    Component.onCompleted: Qt.callLater(refresh)
    function refresh() {
        if (endpoint === null || !supported || writer.running || pending >= 0 || query.running) return
        if (target !== endpoint) percent = -1
        target = endpoint
        if (target) query.exec(base.concat(internal ? ["info"] : ["--terse", "getvcp", "10"]))
        else applySteps()
    }
    function parse(text) {
        if (target === "panel") {
            const field = text.trim().split(",")[3] ?? ""
            return /^\d+%$/.test(field) ? parseInt(field, 10) : -1
        }
        // VCP 10 C <current> <maximum>. The range is monitor-specific.
        const match = /^VCP\s+10\s+C\s+(\d+)\s+(\d+)\s*$/m.exec(text)
        if (!match || +match[2] <= 0 || +match[1] > +match[2]) return -1
        maximum = +match[2]
        return Math.round(+match[1] * 100 / maximum)
    }
    // Read once per burst, including when keys arrive before a slow DDC reply.
    Timer { id: release; interval: 1800; onTriggered: backlight.keySession = false }
    function adjust(amount) {
        if (!supported) { failed(); return }
        const ready = available && !query.running
        steps += amount
        keySession = true
        release.restart()
        if (ready) applySteps()
        else Qt.callLater(refresh)
    }
    function applySteps() {
        if (!steps) return
        if (available) {
            const value = Math.max(internal ? 1 : 0, Math.min(100, percent + steps))
            if (value !== percent) request(value)
            feedback(value)
        } else failed()
        steps = 0
    }
    function request(value) {
        if (!available) return
        steps = 0
        percent = pending = value
        writePending()
    }
    function writePending() {
        if (pending < 0 || flush.running || writer.running || query.running) return
        const args = target === "panel" ? ["set", pending + "%"]
            : ["setvcp", "10", String(Math.round(pending * maximum / 100))]
        pending = -1
        // Send the first movement immediately. Coalesce only subsequent writes.
        flush.start()
        writer.exec(base.concat(args))
    }
    Timer { id: flush; interval: backlight.internal ? 60 : 150; onTriggered: backlight.writePending() }
    Process {
        id: query
        environment: ({LC_ALL: "C"})
        stdout: StdioCollector { id: result }
        onExited: (code, status) => {
            if (backlight.pending >= 0) Qt.callLater(backlight.writePending)
            else if (backlight.endpoint !== null && backlight.target !== backlight.endpoint)
                Qt.callLater(backlight.refresh)
            else {
                backlight.percent = code === 0 && status === 0 ? backlight.parse(result.text) : -1
                backlight.applySteps()
            }
        }
    }
    Process {
        id: writer
        onExited: (code, status) => {
            if (backlight.pending >= 0) {
                Qt.callLater(backlight.writePending)
            } else if (code !== 0 || status !== 0) {
                backlight.percent = -1
                backlight.failed()
                Qt.callLater(backlight.refresh)
            } else if (backlight.target !== backlight.endpoint) {
                Qt.callLater(backlight.refresh)
            }
        }
    }
}
