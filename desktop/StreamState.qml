import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: state
    function refresh() { debounce.restart() }

    // Only unit lifecycle messages trigger a refresh. Never parse translated log text.
    Process {
        running: true
        command: ["journalctl", "--user", "--follow", "--lines=1", "--quiet",
                  "--output=json", "--output-fields=MESSAGE_ID", "USER_UNIT=game-stream.service"]
        stdout: SplitParser { onRead: state.refresh() }
    }
    Timer {
        id: debounce
        interval: 80
        onTriggered: {
            if (query.running) restart()
            else query.running = true
        }
    }
    Process {
        id: query
        running: true
        command: ["systemctl", "--user", "show", "--property=ActiveState", "--value", "game-stream.service"]
        stdout: StdioCollector { onStreamFinished: state.activeState = text.trim() }
    }
    property string activeState: ""
    readonly property bool online: ["active", "reloading", "refreshing"].includes(activeState)
    readonly property bool available: online || ["inactive", "failed"].includes(activeState)
    readonly property bool starting: activeState === "activating"
    readonly property bool stopping: activeState === "deactivating"
}
