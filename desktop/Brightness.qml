import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: backlight
    required property string outputName
    required property bool opened
    readonly property bool internal: /^eDP-\d+$/.test(outputName)
    readonly property bool supported: internal || monitor.external(outputName)
    readonly property var endpoint: !opened ? null : internal ? "panel" : monitor.value
    readonly property bool loading: endpoint === null || target !== endpoint || query.running
    readonly property bool available: percent >= 0 && target === endpoint
    property int percent: -1
    property int maximum: 100
    property int pending: -1
    property string target: ""
    signal failed()

    MonitorEdid {
        id: monitor
        outputName: backlight.opened && !backlight.internal ? backlight.outputName : ""
    }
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
    function request(value) {
        if (percent < 0 || !target || target !== endpoint) return
        percent = pending = value
        if (!flush.running) flush.start()
    }
    function writePending() {
        if (pending < 0 || flush.running || writer.running || query.running) return
        const args = target === "panel" ? ["set", pending + "%"]
            : ["setvcp", "10", String(Math.round(pending * maximum / 100))]
        pending = -1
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
            else backlight.percent = code === 0 && status === 0 ? backlight.parse(result.text) : -1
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
