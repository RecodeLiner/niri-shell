import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: backlight
    // Use the same panel as the Niri brightness keys, even on hybrid graphics.
    readonly property var base: ["brightnessctl", "-m", "-d", "amdgpu_bl*"]
    property int percent: -1
    property int pending: -1
    signal failed()

    function refresh() {
        if (!query.running && !writer.running && pending < 0) query.running = true
    }
    function request(value) {
        percent = pending = value
        if (!flush.running) flush.start()
    }
    // Coalesce drag events; never race two writes, or lose the final position.
    function writePending() {
        if (pending < 0 || flush.running || writer.running || query.running) return
        writer.command = base.concat(["set", pending + "%"])
        pending = -1
        writer.running = true
    }
    Timer { id: flush; interval: 60; onTriggered: backlight.writePending() }
    Process {
        id: query
        command: backlight.base.concat(["info"])
        onExited: Qt.callLater(backlight.writePending)
        stdout: StdioCollector {
            onStreamFinished: {
                const value = parseInt(text.split(",")[3], 10)
                if (backlight.pending < 0 && !writer.running)
                    backlight.percent = Number.isFinite(value) ? value : -1
            }
        }
    }
    Process {
        id: writer
        onExited: code => {
            if (backlight.pending >= 0) {
                Qt.callLater(backlight.writePending)
            } else if (code !== 0) {
                backlight.failed()
                Qt.callLater(backlight.refresh)
            }
        }
    }
}
