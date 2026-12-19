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
    Timer {
        id: flush
        interval: 60
        onTriggered: {
            if (writer.running || query.running) { restart(); return }
            writer.command = backlight.base.concat(["set", backlight.pending + "%"])
            backlight.pending = -1
            writer.running = true
        }
    }
    Process {
        id: query
        command: backlight.base.concat(["info"])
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
            if (code !== 0 && backlight.pending < 0) {
                backlight.failed()
                Qt.callLater(backlight.refresh)
            }
        }
    }
}
