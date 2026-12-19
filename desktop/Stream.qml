import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: stream
    StreamState { id: unit }
    readonly property bool online: unit.online
    readonly property string label: change.running || unit.starting || unit.stopping ? "…"
        : !unit.available ? "?" : online ? Language.pick("On", "Вкл") : Language.pick("Off", "Выкл")

    function toggle() {
        if (unit.available && !change.running) change.running = true
    }

    Process {
        id: change
        onExited: unit.refresh()
        command: ["game-stream-tray-command", "toggle"]
        stdout: StdioCollector {
            onStreamFinished: {
                const state = text.trim()
                if (state === "on" || state === "off") return
                const message = state === "steam-running"
                    ? Language.pick("Close desktop Steam first.", "Сначала закрой Steam на рабочем столе.")
                    : Language.pick("Could not toggle streaming.", "Не удалось переключить стриминг.")
                Quickshell.execDetached(["notify-send", "Sunshine", message])
            }
        }
    }
}
